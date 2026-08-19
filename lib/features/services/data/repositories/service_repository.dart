import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../models/service_model.dart';
import '../../../../core/constants/app_constants.dart';

class ServiceRepository {
  final FirebaseFirestore _firestore;
  bool _legacyVaronesMigrated = false;

  ServiceRepository(this._firestore);

  CollectionReference get _collection =>
      _firestore.collection(AppConstants.servicesCollection);

  Stream<List<ServiceModel>> watchServices({bool onlyActive = false}) {
    // Filtro de igualdad únicamente; el orden se hace en el cliente
    // para no requerir un índice compuesto en Firestore.
    unawaited(_migrateLegacyVaronesPrice());
    Query query = _collection;
    if (onlyActive) {
      query = query.where('isActive', isEqualTo: true);
    }
    return query.snapshots().map((snap) {
      final list = snap.docs.map((d) => ServiceModel.fromFirestore(d)).toList();
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return list;
    });
  }

  Future<void> createService(ServiceModel service) {
    return _collection.add(service.toFirestore());
  }

  Future<void> updateService(ServiceModel service) {
    return _collection.doc(service.id).update(service.toFirestore());
  }

  Future<void> deleteService(String id) {
    return _collection.doc(id).delete();
  }

  Future<void> toggleActive(String id, bool isActive) {
    return _collection.doc(id).update({'isActive': isActive});
  }

  Future<void> _migrateLegacyVaronesPrice() async {
    if (_legacyVaronesMigrated) return;
    _legacyVaronesMigrated = true;

    try {
      final snap = await _collection.get();
      for (final doc in snap.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final searchText = _normalizeServiceText([
          data['category'],
          data['name'],
          data['description'],
        ].whereType<String>().join(' '));

        final isVarones = searchText.contains('varon') ||
            searchText.contains('varones') ||
            searchText.contains('cabello') ||
            searchText.contains('corte');
        final currentPrice = (data['price'] ?? 0).toDouble();

        if (isVarones && (currentPrice - 15).abs() < 0.01) {
          await _collection.doc(doc.id).update({'price': 25});
        }
      }
    } catch (_) {
      _legacyVaronesMigrated = false;
    }
  }

  String _normalizeServiceText(String input) {
    return input
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}

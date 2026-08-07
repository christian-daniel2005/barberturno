import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/branch_model.dart';

class BranchRepository {
  final FirebaseFirestore _firestore;

  BranchRepository(this._firestore);

  CollectionReference get _collection => _firestore.collection('branches');

  // Sedes predeterminadas en Pampas - Tayacaja
  static final List<BranchModel> defaultPampasBranches = [
    BranchModel(
      id: 'pampas_central',
      name: 'BarberTurno - Sede Plaza de Armas',
      address: 'Jr. Bolognesi N° 142, Plaza de Armas, Pampas',
      phone: '964 123 456',
      isActive: true,
    ),
    BranchModel(
      id: 'pampas_mariscal',
      name: 'BarberTurno - Sede Mariscal Cáceres',
      address: 'Av. Centenario N° 350, Pampas',
      phone: '954 987 654',
      isActive: true,
    ),
    BranchModel(
      id: 'pampas_san_cristobal',
      name: 'BarberTurno - Sede San Cristóbal',
      address: 'Jr. Grau N° 210, Barrio San Cristóbal, Pampas',
      phone: '978 456 123',
      isActive: true,
    ),
  ];

  Stream<List<BranchModel>> watchActiveBranches() {
    return _collection
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snap) {
      if (snap.docs.isEmpty) {
        return defaultPampasBranches;
      }
      return snap.docs
          .map((doc) => BranchModel.fromFirestore(
              doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    });
  }

  Stream<List<BranchModel>> watchAllBranches() {
    return _collection.snapshots().map((snap) {
      if (snap.docs.isEmpty) {
        return defaultPampasBranches;
      }
      return snap.docs
          .map((doc) => BranchModel.fromFirestore(
              doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    });
  }

  Future<void> addBranch(BranchModel branch) async {
    await _collection.add(branch.toFirestore());
  }

  Future<void> toggleBranchStatus(String id, bool isActive) async {
    await _collection.doc(id).update({'isActive': isActive});
  }
}

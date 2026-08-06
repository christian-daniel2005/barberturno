import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/promotion_model.dart';

class PromotionRepository {
  final FirebaseFirestore _firestore;

  PromotionRepository(this._firestore);

  CollectionReference get _collection => _firestore.collection('promotions');

  Stream<List<PromotionModel>> watchAllPromotions() {
    return _collection.snapshots().map((snap) => snap.docs
        .map((doc) => PromotionModel.fromFirestore(
            doc.data() as Map<String, dynamic>, doc.id))
        .toList());
  }

  Future<PromotionModel?> validateCoupon(String code) async {
    final snap = await _collection
        .where('code', isEqualTo: code.trim().toUpperCase())
        .where('isActive', isEqualTo: true)
        .get();

    if (snap.docs.isEmpty) return null;

    final promo = PromotionModel.fromFirestore(
        snap.docs.first.data() as Map<String, dynamic>, snap.docs.first.id);

    if (promo.validUntil.isBefore(DateTime.now())) {
      return null; // Expirado
    }

    return promo;
  }

  Future<void> addPromotion(PromotionModel promo) async {
    await _collection.add(promo.toFirestore());
  }

  Future<void> togglePromotionStatus(String id, bool isActive) async {
    await _collection.doc(id).update({'isActive': isActive});
  }
}

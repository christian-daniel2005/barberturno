import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/points_model.dart';
import '../models/rewards_model.dart';
import '../../../../core/constants/app_constants.dart';

class LoyaltyRepository {
  final FirebaseFirestore _firestore;

  LoyaltyRepository(this._firestore);

  /// Escuchar el total de puntos acumulados del usuario en su documento `users/{uid}`
  Stream<int> watchUserPoints(String uid) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .snapshots()
        .map((snap) {
      if (!snap.exists) return 0;
      final data = snap.data();
      return (data != null && data.containsKey('totalPoints'))
          ? (data['totalPoints'] as int)
          : 0;
    });
  }

  /// Escuchar el historial de transacciones de puntos
  Stream<List<PointsModel>> watchPointsHistory(String uid) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .collection('points_log')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => PointsModel.fromFirestore(d)).toList());
  }

  /// Otorgar puntos por cita completada usando transacción
  Future<void> addPoints({
    required String uid,
    required int points,
    required String reason,
    required String appointmentId,
  }) async {
    final userRef = _firestore.collection(AppConstants.usersCollection).doc(uid);
    final logRef = userRef.collection('points_log').doc();

    await _firestore.runTransaction((transaction) async {
      final userSnap = await transaction.get(userRef);
      int currentPoints = 0;
      if (userSnap.exists && userSnap.data()!.containsKey('totalPoints')) {
        currentPoints = userSnap.data()!['totalPoints'] as int;
      }

      transaction.update(userRef, {
        'totalPoints': currentPoints + points,
      });

      transaction.set(logRef, {
        'pointsEarned': points,
        'reason': reason,
        'appointmentId': appointmentId,
        'createdAt': Timestamp.fromDate(DateTime.now()),
      });
    });
  }

  /// Obtener catálogo de recompensas disponibles
  Stream<List<RewardsModel>> watchAvailableRewards() {
    return _firestore
        .collection('rewards')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => RewardsModel.fromFirestore(d)).toList());
  }
}

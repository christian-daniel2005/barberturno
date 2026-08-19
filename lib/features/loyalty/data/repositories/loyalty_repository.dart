import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/app_constants.dart';
import '../models/points_model.dart';
import '../models/rewards_model.dart';

class LoyaltyRepository {
  final FirebaseFirestore _firestore;

  LoyaltyRepository(this._firestore);

  /// Escuchar el total de puntos acumulados del usuario.
  Stream<int> watchUserPoints(String uid) {
    return watchPointsHistory(uid).map(_calculateBalanceFromHistory);
  }

  /// Escuchar el historial de movimientos de puntos.
  Stream<List<PointsModel>> watchPointsHistory(String uid) {
    late final StreamController<List<PointsModel>> controller;
    StreamSubscription? appointmentsSub;
    StreamSubscription? redemptionsSub;

    Future<void> emitHistory() async {
      try {
        final history = await _loadHistory(uid);
        if (!controller.isClosed) {
          controller.add(history);
        }
        unawaited(syncUserPointsCache(uid));
      } catch (error, stackTrace) {
        if (!controller.isClosed) {
          controller.addError(error, stackTrace);
        }
      }
    }

    controller = StreamController<List<PointsModel>>.broadcast(
      onListen: () {
        final appointmentsStream = _firestore
            .collection(AppConstants.appointmentsCollection)
            .where('clientId', isEqualTo: uid)
            .where('status', isEqualTo: AppConstants.appointmentCompleted)
            .snapshots();

        final redemptionsStream = _firestore
            .collection(AppConstants.usersCollection)
            .doc(uid)
            .collection(AppConstants.pointsLogCollection)
            .where('entryType', isEqualTo: AppConstants.pointsEntryRedeemed)
            .snapshots();

        appointmentsSub = appointmentsStream.listen(
          (_) => emitHistory(),
          onError: controller.addError,
        );
        redemptionsSub = redemptionsStream.listen(
          (_) => emitHistory(),
          onError: controller.addError,
        );

        emitHistory();
      },
      onCancel: () async {
        await appointmentsSub?.cancel();
        await redemptionsSub?.cancel();
      },
    );

    return controller.stream;
  }

  /// Sincroniza la caché de puntos del usuario con el historial real.
  ///
  /// Esto sirve para primera carga y para limpiar posibles valores viejos.
  Future<void> syncUserPointsCache(String uid) async {
    final total = _calculateBalanceFromHistory(await _loadHistory(uid));
    await _firestore.collection(AppConstants.usersCollection).doc(uid).set({
      'totalPoints': total,
    }, SetOptions(merge: true));
  }

  /// Canjea una recompensa descontando puntos y dejando rastro en `points_log`.
  ///
  /// La operación es transaccional sobre el doc del usuario para evitar dobles
  /// clics o redenciones concurrentes.
  Future<void> redeemReward({
    required String uid,
    required RewardsModel reward,
    required String requestId,
  }) async {
    await syncUserPointsCache(uid);

    final userRef =
        _firestore.collection(AppConstants.usersCollection).doc(uid);
    final logRef = userRef
        .collection(AppConstants.pointsLogCollection)
        .doc('redeem_$requestId');

    await _firestore.runTransaction((transaction) async {
      final existingRedemption = await transaction.get(logRef);
      if (existingRedemption.exists) {
        throw Exception('Este canje ya fue procesado.');
      }

      final userSnap = await transaction.get(userRef);
      final currentPoints =
          (userSnap.data()?['totalPoints'] as num?)?.toInt() ?? 0;
      if (currentPoints < reward.pointsCost) {
        throw Exception(
            'No tienes puntos suficientes para canjear esta recompensa.');
      }

      transaction.set(
        userRef,
        {
          'totalPoints': FieldValue.increment(-reward.pointsCost),
        },
        SetOptions(merge: true),
      );

      transaction.set(logRef, {
        'pointsEarned': -reward.pointsCost,
        'reason': 'Canje de recompensa: ${reward.name}',
        'rewardId': reward.id,
        'rewardName': reward.name,
        'redemptionRequestId': requestId,
        'entryType': AppConstants.pointsEntryRedeemed,
        'createdAt': Timestamp.fromDate(DateTime.now()),
      });
    });
  }

  /// Obtener catálogo de recompensas disponibles
  Stream<List<RewardsModel>> watchAvailableRewards() {
    return _firestore
        .collection(AppConstants.rewardsCollection)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => RewardsModel.fromFirestore(d)).toList());
  }

  Future<List<PointsModel>> _loadHistory(String uid) async {
    final completedAppointments = await _firestore
        .collection(AppConstants.appointmentsCollection)
        .where('clientId', isEqualTo: uid)
        .where('status', isEqualTo: AppConstants.appointmentCompleted)
        .get();

    final redemptions = await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .collection(AppConstants.pointsLogCollection)
        .where('entryType', isEqualTo: AppConstants.pointsEntryRedeemed)
        .get();

    final history = <PointsModel>[
      ...completedAppointments.docs.map(PointsModel.fromAppointment),
      ...redemptions.docs
          .map(PointsModel.fromFirestore)
          .where((entry) => entry.pointsEarned < 0),
    ];

    history.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return history;
  }

  int _calculateBalanceFromHistory(List<PointsModel> history) {
    return history.fold<int>(0, (balance, entry) => balance + entry.pointsEarned);
  }
}

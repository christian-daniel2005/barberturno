import 'package:barber_turno/features/loyalty/data/models/points_model.dart';
import 'package:barber_turno/core/constants/app_constants.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_test/flutter_test.dart';

class MockDocumentSnapshot extends Mock implements DocumentSnapshot<Map<String, dynamic>> {}

void main() {
  group('PointsModel', () {
    test('fromAppointment crea un movimiento de puntos ganado', () {
      final doc = MockDocumentSnapshot();
      when(() => doc.id).thenReturn('appt_123');
      when(() => doc.data()).thenReturn({
        'pointsAwarded': 20,
        'serviceName': 'Corte de Cabello',
        'createdAt': Timestamp.fromDate(DateTime(2026, 8, 19, 10, 0)),
      });

      final model = PointsModel.fromAppointment(doc);

      expect(model.id, 'appt_123');
      expect(model.pointsEarned, 20);
      expect(model.reason, 'Servicio atendido: Corte de Cabello');
      expect(model.appointmentId, 'appt_123');
      expect(model.entryType, AppConstants.pointsEntryEarned);
      expect(model.isRedemption, isFalse);
    });

    test('fromFirestore crea un movimiento de redención', () {
      final doc = MockDocumentSnapshot();
      when(() => doc.id).thenReturn('redeem_123');
      when(() => doc.data()).thenReturn({
        'pointsEarned': -100,
        'reason': 'Canje de recompensa: Corte gratis BarberTurno',
        'appointmentId': '',
        'redemptionRequestId': 'req_001',
        'entryType': AppConstants.pointsEntryRedeemed,
        'rewardId': 'reward_001',
        'rewardName': 'Corte gratis BarberTurno',
        'createdAt': Timestamp.fromDate(DateTime(2026, 8, 19, 12, 0)),
      });

      final model = PointsModel.fromFirestore(doc);

      expect(model.id, 'redeem_123');
      expect(model.pointsEarned, -100);
      expect(model.reason, 'Canje de recompensa: Corte gratis BarberTurno');
      expect(model.entryType, AppConstants.pointsEntryRedeemed);
      expect(model.redemptionRequestId, 'req_001');
      expect(model.rewardId, 'reward_001');
      expect(model.rewardName, 'Corte gratis BarberTurno');
      expect(model.isRedemption, isTrue);
    });

    test('toFirestore conserva la estructura base del movimiento', () {
      final model = PointsModel(
        id: 'x',
        pointsEarned: 20,
        reason: 'Servicio atendido: Corte de Cabello',
        appointmentId: 'appt_123',
        createdAt: DateTime(2026, 8, 19, 10, 0),
      );

      final firestore = model.toFirestore();

      expect(firestore['pointsEarned'], 20);
      expect(firestore['reason'], 'Servicio atendido: Corte de Cabello');
      expect(firestore['appointmentId'], 'appt_123');
      expect(firestore['entryType'], AppConstants.pointsEntryEarned);
    });
  });
}

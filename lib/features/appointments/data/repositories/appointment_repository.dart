import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/appointment_model.dart';
import '../../../../core/constants/app_constants.dart';

class AppointmentRepository {
  final FirebaseFirestore _firestore;

  AppointmentRepository(this._firestore);

  CollectionReference get _collection =>
      _firestore.collection(AppConstants.appointmentsCollection);

  Future<void> createAppointment(AppointmentModel appointment) async {
    // Usamos runTransaction para asegurar exclusión mutua en reservas concurrentes.
    // Para ello, creamos un ID determinista basado en el barbero y la hora.
    final docId =
        '${appointment.barberId}_${appointment.dateTime.millisecondsSinceEpoch}';
    final docRef = _collection.doc(docId);
    final busySlotRef = _firestore.collection('busy_slots').doc(docId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (snapshot.exists) {
        final data = snapshot.data() as Map<String, dynamic>;
        final status = data['status'] as String?;
        if (status == AppConstants.appointmentPending ||
            status == AppConstants.appointmentConfirmed) {
          throw Exception(
              'El horario ya no está disponible. Alguien más lo reservó.');
        }
      }
      transaction.set(docRef, appointment.toFirestore());
      transaction.set(busySlotRef, {
        'appointmentId': docId,
        'clientId': appointment.clientId,
        'barberId': appointment.barberId,
        'dateTime': Timestamp.fromDate(appointment.dateTime),
        'durationMinutes': appointment.durationMinutes,
      });
    });
  }

  Future<void> updateStatus(String id, String status) async {
    final currentSnap = await _collection.doc(id).get();
    if (!currentSnap.exists) {
      throw Exception('La cita no existe.');
    }
    final currentData = currentSnap.data() as Map<String, dynamic>;
    final currentStatus = currentData['status'] as String?;

    if (currentStatus == status) {
      return;
    }

    if (status == AppConstants.appointmentCancelled ||
        status == AppConstants.appointmentRejected) {
      final batch = _firestore.batch();
      batch.update(_collection.doc(id), {'status': status});
      batch.delete(_firestore.collection('busy_slots').doc(id));
      return batch.commit();
    }

    if (status == AppConstants.appointmentCompleted) {
      // Al completar, la cita ya ocupó su lugar y liberamos el slot ocupado
      // para que ese horario vuelva a aparecer como disponible.
      final clientId = currentData['clientId'] as String? ?? '';
      final serviceName = currentData['serviceName'] as String? ?? '';
      final userRef =
          _firestore.collection(AppConstants.usersCollection).doc(clientId);
      final logRef = userRef.collection('points_log').doc(id);
      final batch = _firestore.batch();
      batch.update(_collection.doc(id), {
        'status': status,
        'pointsAwarded': AppConstants.pointsPerCompletedService,
        'completedAt': Timestamp.fromDate(DateTime.now()),
      });
      batch.delete(_firestore.collection('busy_slots').doc(id));

      if (clientId.isNotEmpty) {
        batch.set(
          userRef,
          {
            'totalPoints':
                FieldValue.increment(AppConstants.pointsPerCompletedService),
          },
          SetOptions(merge: true),
        );
        batch.set(logRef, {
          'pointsEarned': AppConstants.pointsPerCompletedService,
          'reason': 'Cita completada: $serviceName',
          'appointmentId': id,
          'entryType': 'earned',
          'createdAt': Timestamp.fromDate(DateTime.now()),
        });
      }

      return batch.commit();
    }

    return _collection.doc(id).update({'status': status});
  }

  /// Citas de un cliente (más recientes primero).
  /// Firestore hace el ordenamiento para evitar trabajo extra en el cliente.
  Stream<List<AppointmentModel>> watchClientAppointments(String clientId) {
    return _collection.where('clientId', isEqualTo: clientId).snapshots().map((snap) {
      final items = snap.docs
          .map((d) => AppointmentModel.fromFirestore(d))
          .toList();
      items.sort((a, b) => b.dateTime.compareTo(a.dateTime));
      return items;
    });
  }

  /// Citas activas (pendientes y confirmadas) — pestaña "Próximas".
  Stream<List<AppointmentModel>> watchClientUpcoming(String clientId) {
    return watchClientAppointments(clientId).map((all) => all
        .where((a) =>
            a.status == AppConstants.appointmentPending ||
            a.status == AppConstants.appointmentConfirmed)
        .toList());
  }

  /// Citas pasadas (completadas, canceladas, rechazadas) — pestaña "Historial".
  Stream<List<AppointmentModel>> watchClientHistory(String clientId) {
    return watchClientAppointments(clientId).map((all) => all
        .where((a) =>
            a.status == AppConstants.appointmentCompleted ||
            a.status == AppConstants.appointmentCancelled ||
            a.status == AppConstants.appointmentRejected)
        .toList());
  }

  Stream<List<AppointmentModel>> watchBarberAppointmentsForDay({
    required String barberId,
    required DateTime day,
  }) {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    return _collection
        .where('barberId', isEqualTo: barberId)
        .snapshots()
        .map((snap) {
      final items = snap.docs
          .map((d) => AppointmentModel.fromFirestore(d))
          .where((a) => !a.dateTime.isBefore(start) && a.dateTime.isBefore(end))
          .toList();
      items.sort((a, b) => a.dateTime.compareTo(b.dateTime));
      return items;
    });
  }

  /// Todas las citas (panel admin), más recientes primero.
  Stream<List<AppointmentModel>> watchAllAppointments() {
    return _collection.orderBy('dateTime', descending: true).snapshots().map((snap) {
      final items = snap.docs
          .map((d) => AppointmentModel.fromFirestore(d))
          .toList();
      items.sort((a, b) => b.dateTime.compareTo(a.dateTime));
      return items;
    });
  }

  /// Intervalos ocupados de un barbero en un día (citas activas con su duración).
  /// Se devuelve (start, durationMinutes) para que el motor de disponibilidad
  /// pueda descartar slots que se solapen con la duración completa de la cita.
  Future<List<({DateTime start, int durationMinutes})>> getBusySlots({
    required String barberId,
    required DateTime day,
  }) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    final snap = await _firestore
        .collection('busy_slots')
        .where('barberId', isEqualTo: barberId)
        .get();
    final slots = <({DateTime start, int durationMinutes})>[];
    for (final d in snap.docs) {
      final data = d.data();
      final ts = data['dateTime'];
      if (ts is! Timestamp) continue;
      final dt = ts.toDate();
      if (dt.isBefore(start) || !dt.isBefore(end)) continue;
      final durationMinutes = (data['durationMinutes'] as num?)?.toInt() ?? 30;
      slots.add((start: dt, durationMinutes: durationMinutes));
    }
    slots.sort((a, b) => a.start.compareTo(b.start));
    return slots;
  }
}

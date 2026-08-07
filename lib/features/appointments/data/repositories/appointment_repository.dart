import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/appointment_model.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../loyalty/data/repositories/loyalty_repository.dart';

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
    final slotRef = _firestore.collection('busy_slots').doc(docId);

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

      // Escribir el documento anónimo en busy_slots para el cálculo de disponibilidad
      transaction.set(slotRef, {
        'barberId': appointment.barberId,
        'dateTime': Timestamp.fromDate(appointment.dateTime),
        'durationMinutes': appointment.durationMinutes,
      });
    });
  }

  Future<void> updateStatus(String id, String status, {LoyaltyRepository? loyaltyRepo}) async {
    if (status == AppConstants.appointmentCancelled ||
        status == AppConstants.appointmentRejected) {
      final batch = _firestore.batch();
      batch.update(_collection.doc(id), {'status': status});
      batch.delete(_firestore.collection('busy_slots').doc(id));
      return batch.commit();
    }

    if (status == AppConstants.appointmentCompleted) {
      if (loyaltyRepo != null) {
        final docSnap = await _collection.doc(id).get();
        if (docSnap.exists) {
          final data = docSnap.data() as Map<String, dynamic>;
          final clientId = data['clientId'] as String;
          final price = (data['servicePrice'] as num).toDouble();
          final serviceName = data['serviceName'] as String;
          final points = (price * AppConstants.pointsPerSol).round();

          await loyaltyRepo.addPoints(
            uid: clientId,
            points: points,
            reason: 'Cita completada: $serviceName',
            appointmentId: id,
          );
        }
      }

      // Al completar, la cita ya ocupó su lugar y liberamos el slot ocupado
      // para que ese horario vuelva a aparecer como disponible.
      final batch = _firestore.batch();
      batch.update(_collection.doc(id), {'status': status});
      batch.delete(_firestore.collection('busy_slots').doc(id));
      return batch.commit();
    }

    return _collection.doc(id).update({'status': status});
  }

  /// Citas de un cliente (más recientes primero).
  /// Filtro de igualdad únicamente; el orden se hace en el cliente
  /// para evitar índices compuestos en Firestore.
  Stream<List<AppointmentModel>> watchClientAppointments(String clientId) {
    return _collection
        .where('clientId', isEqualTo: clientId)
        .snapshots()
        .map((snap) {
      final list =
          snap.docs.map((d) => AppointmentModel.fromFirestore(d)).toList();
      list.sort((a, b) => b.dateTime.compareTo(a.dateTime));
      return list;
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
    // Igualdad simple (barberId) + filtro del día y orden en el cliente
    // para no requerir un índice compuesto en Firestore.
    return _collection
        .where('barberId', isEqualTo: barberId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => AppointmentModel.fromFirestore(d))
          .where((a) =>
              !a.dateTime.isBefore(start) && a.dateTime.isBefore(end))
          .toList()
        ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
      return list;
    });
  }

  /// Todas las citas (panel admin), más recientes primero.
  Stream<List<AppointmentModel>> watchAllAppointments() {
    return _collection.snapshots().map((snap) {
      final list =
          snap.docs.map((d) => AppointmentModel.fromFirestore(d)).toList();
      list.sort((a, b) => b.dateTime.compareTo(a.dateTime));
      return list;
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
    // Consultamos solo por igualdad (barberId) y filtramos el rango del día
    // en el cliente para no depender de un índice compuesto en Firestore.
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
      slots.add((
        start: dt,
        durationMinutes: data['durationMinutes'] as int,
      ));
    }
    return slots;
  }
}

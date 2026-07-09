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
    final docId = '${appointment.barberId}_${appointment.dateTime.millisecondsSinceEpoch}';
    final docRef = _collection.doc(docId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (snapshot.exists) {
        final data = snapshot.data() as Map<String, dynamic>;
        final status = data['status'] as String?;
        if (status == AppConstants.appointmentPending || status == AppConstants.appointmentConfirmed) {
          throw Exception('El horario ya no está disponible. Alguien más lo reservó.');
        }
      }
      transaction.set(docRef, appointment.toFirestore());
    });
  }

  Future<void> updateStatus(String id, String status) {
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

  Stream<List<AppointmentModel>> watchBarberAppointmentsForDay({
    required String barberId,
    required DateTime day,
  }) {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    return _collection
        .where('barberId', isEqualTo: barberId)
        .where('dateTime', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('dateTime', isLessThan: Timestamp.fromDate(end))
        .orderBy('dateTime', descending: false)
        .snapshots()
        .map((snap) {
      return snap.docs.map((d) => AppointmentModel.fromFirestore(d)).toList();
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

  Future<List<DateTime>> getBusyStarts({
    required String barberId,
    required DateTime day,
  }) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    final snap = await _collection
        .where('barberId', isEqualTo: barberId)
        .where('dateTime', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('dateTime', isLessThan: Timestamp.fromDate(end))
        .get();
    return snap.docs
        .map((d) => AppointmentModel.fromFirestore(d))
        .where((a) => (a.status == AppConstants.appointmentPending ||
                a.status == AppConstants.appointmentConfirmed))
        .map((a) => a.dateTime)
        .toList();
  }
}

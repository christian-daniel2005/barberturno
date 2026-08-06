import 'package:flutter_test/flutter_test.dart';

import 'package:barber_turno/features/schedule/data/models/business_hours_model.dart';
import 'package:barber_turno/features/schedule/domain/availability_engine.dart';

void main() {
  // Barbershop: Lunes a Sábado, 09:00 - 20:00, slots de 30 min.
  final hours = BusinessHoursModel(
    openHour: 9,
    closeHour: 20,
    slotMinutes: 30,
    workingDays: const [1, 2, 3, 4, 5, 6],
  );
  final date = DateTime(2026, 8, 10); // Lunes
  final current = DateTime(2026, 8, 10, 8, 0); // Hoy a las 08:00

  List<DateTime> slots({
    int serviceDuration = 30,
    List<({DateTime start, int durationMinutes})> busy = const [],
    DateTime? now,
  }) {
    return AvailabilityEngine.availableSlots(
      date: date,
      hours: hours,
      serviceDuration: serviceDuration,
      busy: busy,
      now: now ?? current,
    );
  }

  DateTime at(int hour, int minute) => DateTime(2026, 8, 10, hour, minute);

  group('AvailabilityEngine', () {
    test('genera slots desde la apertura hasta que quepa el servicio', () {
      final result = slots();
      expect(result.first, at(9, 0));
      // Último slot debe terminar exactamente a las 20:00 (19:30 + 30).
      expect(result.last, at(19, 30));
      // 09:00..19:30 cada 30 min => 22 slots.
      expect(result.length, 22);
    });

    test('retorna vacío en día no laborable', () {
      final sunday = DateTime(2026, 8, 9); // Domingo
      final result = AvailabilityEngine.availableSlots(
        date: sunday,
        hours: hours,
        serviceDuration: 30,
        busy: const [],
        now: current,
      );
      expect(result, isEmpty);
    });

    test('descarta el minuto de inicio exacto de una cita', () {
      final result = slots(busy: [(start: at(10, 0), durationMinutes: 30)]);
      expect(result.contains(at(10, 0)), isFalse);
      expect(result.contains(at(10, 30)), isTrue);
    });

    test(
        'REGRESIÓN: descarta slots que caen dentro de la duración de una cita '
        'aunque su inicio sea distinto', () {
      // Cita de 90 min a las 10:00 (10:00 - 11:30).
      final busy = [(start: at(10, 0), durationMinutes: 90)];
      final result = slots(serviceDuration: 30, busy: busy);
      // El bug anterior ofrecía 10:30 y 11:00 porque solo miraba el minuto 600.
      expect(result.contains(at(10, 30)), isFalse);
      expect(result.contains(at(11, 0)), isFalse);
      // El slot que empieza justo cuando termina la cita sí debe existir.
      expect(result.contains(at(11, 30)), isTrue);
    });

    test('un servicio largo que inicia antes de una cita se descarta', () {
      // Cita de 30 min a las 10:30 (10:30 - 11:00).
      final busy = [(start: at(10, 30), durationMinutes: 30)];
      // Servicio de 60 min que empezaría a las 10:00 => solapa 10:30-11:00.
      final result = slots(serviceDuration: 60, busy: busy);
      expect(result.contains(at(10, 0)), isFalse);
      // Servicio de 60 min a las 10:30 => termina 11:30, termina de solapar.
      expect(result.contains(at(10, 30)), isFalse);
      // 11:00 - 12:00 no solapa la cita => disponible.
      expect(result.contains(at(11, 0)), isTrue);
    });

    test('el bloqueo del barbero ocupa un slot completo', () {
      // Bloqueo de 10:00 a 10:30 (duración = slotMinutes).
      final busy = [(start: at(10, 0), durationMinutes: 30)];
      final result = slots(serviceDuration: 30, busy: busy);
      expect(result.contains(at(9, 30)), isTrue);
      expect(result.contains(at(10, 0)), isFalse);
      expect(result.contains(at(10, 30)), isTrue);
    });

    test('descarta slots pasados si la fecha es hoy', () {
      // Ahora son las 11:20.
      final now = DateTime(2026, 8, 10, 11, 20);
      final result = slots(now: now);
      expect(result.contains(at(11, 0)), isFalse);
      expect(result.contains(at(11, 30)), isTrue);
    });
  });
}

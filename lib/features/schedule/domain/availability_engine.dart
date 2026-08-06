import '../data/models/business_hours_model.dart';

/// =========================================================================
/// MOTOR DE DISPONIBILIDAD DE HORARIOS (AvailabilityEngine)
/// =========================================================================
/// Este es el núcleo lógico/matemático del módulo de citas. Como ingeniero,
/// su objetivo es calcular qué franjas de tiempo están libres para que un
/// cliente reserve.
///
/// Para evitar problemas de zonas horarias complejas al realizar comparaciones,
/// el motor normaliza todas las horas a "minutos transcurridos desde la medianoche"
/// (por ejemplo, 09:00 AM = 9 * 60 = 540 minutos).
class AvailabilityEngine {
  AvailabilityEngine._();

  /// Genera la lista de horarios disponibles para [date].
  ///
  /// - [hours]: configuración general de la barbería (días laborales, hora de apertura/cierre, etc.).
  /// - [serviceDuration]: minutos que dura el servicio elegido (ej. corte simple = 30 min).
  /// - [busy]: intervalos ya ocupados como (start, durationMinutes). Cada cita
  ///   ocupa desde su [start] hasta `start + durationMinutes`; los bloqueos del
  ///   barbero se modelan con duración igual a `hours.slotMinutes`.
  /// - [now]: hora actual (para descartar slots pasados si la fecha es hoy).
  static List<DateTime> availableSlots({
    required DateTime date,
    required BusinessHoursModel hours,
    required int serviceDuration,
    required List<({DateTime start, int durationMinutes})> busy,
    DateTime? now,
  }) {
    // PASO 1: Validación del día de la semana.
    // date.weekday devuelve de 1 (Lunes) a 7 (Domingo).
    // Si la barbería no trabaja ese día de la semana, retornamos lista vacía.
    if (!hours.workingDays.contains(date.weekday)) {
      return [];
    }

    // Identificamos si el día de reserva es el día de hoy para no ofrecer
    // horarios que ya transcurrieron en el reloj del cliente.
    final current = now ?? DateTime.now();
    final isToday = date.year == current.year &&
        date.month == current.month &&
        date.day == current.day;

    // PASO 2: Normalización de intervalos ocupados a minutos absolutos del día.
    // Ejemplo: una cita a las 10:30 AM con duración 60 min se convierte en
    // (10 * 60) + 30 = 630 hasta 690 minutos (11:30 AM).
    final busyIntervals = busy.map((b) {
      final startMin = b.start.hour * 60 + b.start.minute;
      return (start: startMin, end: startMin + b.durationMinutes);
    }).toList();

    // PASO 3: Convertir horas límites de la barbería a minutos absolutos.
    final openMin = hours.openHour * 60; // Ejemplo: 9:00 AM -> 540 min
    final closeMin = hours.closeHour * 60; // Ejemplo: 8:00 PM -> 1200 min
    final step = hours.slotMinutes; // Frecuencia del reloj (ej: cada 30 min)

    final slots = <DateTime>[];

    // PASO 4: Generación y filtrado de franjas horarias (Slots).
    // Iteramos desde la hora de apertura hasta el cierre.
    // Nos aseguramos de que el servicio quepa antes de la hora de cierre (m + serviceDuration <= closeMin).
    for (int m = openMin; m + serviceDuration <= closeMin; m += step) {
      // Un slot [m, m+serviceDuration) queda DESCARTADO si su rango se solapa
      // con algún intervalo ocupado: se solapan si m < finOcupado y inicioOcupado < m+serviceDuration.
      // Así se bloquean también los inicios que caen *dentro* de una cita larga,
      // no únicamente el minuto exacto donde empieza la cita.
      final slotEnd = m + serviceDuration;
      final overlaps = busyIntervals.any((b) => m < b.end && b.start < slotEnd);
      if (overlaps) continue;

      // Reconstruimos el minuto a un objeto DateTime real para ese día.
      final slot = DateTime(date.year, date.month, date.day, m ~/ 60, m % 60);

      // Si la cita es hoy, descartamos los horarios que ya pasaron.
      if (isToday && slot.isBefore(current)) continue;

      // El slot está libre, lo añadimos a las opciones disponibles para el cliente.
      slots.add(slot);
    }

    return slots;
  }
}

class AppConstants {
  AppConstants._();

  // Nombre de la app
  static const String appName = 'BarberTurno';
  static const String appVersion = '3.0.0';

  // Colecciones de Firestore
  static const String usersCollection = 'users';
  static const String barbersCollection = 'barbers';
  static const String servicesCollection = 'services';
  static const String appointmentsCollection = 'appointments';
  static const String schedulesCollection = 'schedules';

  // Roles de usuario
  static const String roleClient = 'client';
  static const String roleBarber = 'barber';
  static const String roleAdmin = 'admin';

  // Estados de cita
  static const String appointmentPending = 'pending';
  static const String appointmentConfirmed = 'confirmed';
  static const String appointmentRejected = 'rejected';
  static const String appointmentCompleted = 'completed';
  static const String appointmentCancelled = 'cancelled';

  // Configuración de fidelización
  static const int pointsPerCompletedService = 20; // 20 puntos por cada servicio atendido
  static const int pointsNeededForFreeHaircut = 100; // 5 servicios = 100 puntos = 1 corte gratis
  static const String rewardsCollection = 'rewards';
  static const String pointsLogCollection = 'points_log';
  static const String pointsEntryEarned = 'earned';
  static const String pointsEntryRedeemed = 'redeemed';

  // Configuración de horarios
  static const int defaultOpenHour = 9; // 9:00 AM
  static const int defaultCloseHour = 19; // 7:00 PM
  static const int slotDurationMinutes = 30;

  // Categorías de servicio (el admin asigna barberos según su especialidad)
  static const List<String> serviceCategories = [
    'Corte',
    'Barba',
    'Afeitado',
    'Tintura',
    'Peinado',
    'Otro',
  ];
}

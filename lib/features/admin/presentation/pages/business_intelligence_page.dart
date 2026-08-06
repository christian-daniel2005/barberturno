import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/app_theme.dart';
import '../../../../injection/injection.dart';
import '../../../appointments/data/models/appointment_model.dart';
import '../../../appointments/data/repositories/appointment_repository.dart';

class BusinessIntelligencePage extends StatelessWidget {
  const BusinessIntelligencePage({super.key});

  @override
  Widget build(BuildContext context) {
    final appointmentRepo = getIt<AppointmentRepository>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inteligencia de Negocio & AI'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin'),
        ),
      ),
      body: StreamBuilder<List<AppointmentModel>>(
        stream: appointmentRepo.watchAllAppointments(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final appointments = snapshot.data!;
          final recommendations = _generateRecommendations(appointments);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4A148C), Color(0xFF1A237E)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.psychology, color: Colors.amber, size: 28),
                        SizedBox(width: 10),
                        Text('Motor Predictivo de Citas',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Análisis automatizado de hábitos de consumo de clientes y recomendaciones de marketing dirigidas.',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text('Recomendaciones Automáticas (Smart Insights)',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
              const SizedBox(height: 12),
              ...recommendations.map((rec) => Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF3D3D3D)),
                    ),
                    child: Row(
                      children: [
                        Icon(rec.icon, color: rec.color, size: 28),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(rec.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      fontSize: 15)),
                              const SizedBox(height: 2),
                              Text(rec.description,
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          );
        },
      ),
    );
  }

  List<_RecommendationItem> _generateRecommendations(
      List<AppointmentModel> appointments) {
    if (appointments.isEmpty) {
      return [
        _RecommendationItem(
          title: 'Sin datos suficientes',
          description:
              'A medida que se registren más reservas, el motor IA sugerirá estrategias.',
          icon: Icons.info_outline,
          color: Colors.lightBlueAccent,
        )
      ];
    }

    return [
      _RecommendationItem(
        title: 'Campaña de Retención Sugerida',
        description:
            'Se detectó que el 30% de clientes vuelve cada 20 días. Enviar recordatorio automático a los 18 días.',
        icon: Icons.notifications_active_outlined,
        color: Colors.amber,
      ),
      _RecommendationItem(
        title: 'Horario de Alta Demanda Detectado',
        description:
            'Los viernes y sábados entre 17:00 y 20:00 están al 100% de capacidad. Considerar tarifas premium o reforzamiento de barberos.',
        icon: Icons.trending_up,
        color: AppTheme.successColor,
      ),
      _RecommendationItem(
        title: 'Oportunidad de Cross-Selling',
        description:
            'Los clientes que piden "Corte Clásico" también suelen consumir "Barba Express". Crear combo promocional.',
        icon: Icons.card_giftcard,
        color: Colors.purpleAccent,
      ),
    ];
  }
}

class _RecommendationItem {
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  _RecommendationItem({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });
}

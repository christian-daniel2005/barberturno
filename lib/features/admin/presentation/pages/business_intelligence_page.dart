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
        title: const Text('Inteligencia de Negocio'),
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
                        Text('Motor de Patrones de Citas',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Análisis automatizado de reservas, demanda y patrones de uso con recomendaciones operativas.',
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
              'A medida que se registren más reservas, se mostrarán patrones de demanda y uso.',
          icon: Icons.info_outline,
          color: Colors.lightBlueAccent,
        )
      ];
    }

    final sorted = [...appointments]..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    final now = DateTime.now();
    final last7Start = now.subtract(const Duration(days: 7));
    final prev7Start = now.subtract(const Duration(days: 14));

    final last7 = sorted.where((a) => a.dateTime.isAfter(last7Start)).toList();
    final prev7 = sorted
        .where((a) => a.dateTime.isAfter(prev7Start) && a.dateTime.isBefore(last7Start))
        .toList();

    final serviceCounts = <String, int>{};
    final weekdayCounts = <int, int>{};
    final hourCounts = <int, int>{};
    for (final a in sorted) {
      serviceCounts[a.serviceName] = (serviceCounts[a.serviceName] ?? 0) + 1;
      weekdayCounts[a.dateTime.weekday] = (weekdayCounts[a.dateTime.weekday] ?? 0) + 1;
      hourCounts[a.dateTime.hour] = (hourCounts[a.dateTime.hour] ?? 0) + 1;
    }

    final topService = serviceCounts.entries
        .reduce((a, b) => a.value >= b.value ? a : b);
    final topDay = weekdayCounts.entries
        .reduce((a, b) => a.value >= b.value ? a : b);
    final topHour = hourCounts.entries.reduce((a, b) => a.value >= b.value ? a : b);

    final items = <_RecommendationItem>[];

    final trendDiff = last7.length - prev7.length;
    if (prev7.isNotEmpty) {
      final percent = (trendDiff / prev7.length * 100).round();
      items.add(
        _RecommendationItem(
          title: trendDiff >= 0
              ? 'Demanda en crecimiento'
              : 'Demanda en descenso',
          description: trendDiff >= 0
              ? 'En los últimos 7 días hubo ${last7.length} citas, ${percent.abs()}% más que en la semana anterior. Conviene reforzar disponibilidad.'
              : 'En los últimos 7 días hubo ${last7.length} citas, ${percent.abs()}% menos que en la semana anterior. Conviene activar campañas de retorno.',
          icon: trendDiff >= 0 ? Icons.trending_up : Icons.trending_down,
          color: trendDiff >= 0 ? AppTheme.successColor : AppTheme.warningColor,
        ),
      );
    }

    final serviceShare = (topService.value / sorted.length * 100).round();
    items.add(
      _RecommendationItem(
        title: 'Servicio más solicitado',
        description:
            '${topService.key} concentra $serviceShare% de las citas registradas. Es el mejor candidato para combos o prioridad de stock.',
        icon: Icons.content_cut,
        color: Colors.amber,
      ),
    );

    final dayLabel = _weekdayLabel(topDay.key);
    final hourLabel = '${topHour.key.toString().padLeft(2, '0')}:00';
    items.add(
      _RecommendationItem(
        title: 'Pico operativo detectado',
        description:
            'El mayor volumen se concentra el $dayLabel alrededor de las $hourLabel. Ese bloque horario merece más atención en la agenda.',
        icon: Icons.schedule,
        color: AppTheme.primaryColor,
      ),
    );

    final lastAppointment = sorted.last.dateTime;
    final daysSinceLast = now.difference(lastAppointment).inDays;
    if (daysSinceLast >= 10) {
      items.add(
        _RecommendationItem(
          title: 'Retención recomendada',
          description:
              'La última cita registrada fue hace $daysSinceLast días. Conviene revisar mensajes de seguimiento o recordatorios.',
          icon: Icons.notifications_active_outlined,
          color: Colors.purpleAccent,
        ),
      );
    }

    return items;
  }

  String _weekdayLabel(int weekday) {
    const labels = {
      DateTime.monday: 'lunes',
      DateTime.tuesday: 'martes',
      DateTime.wednesday: 'miércoles',
      DateTime.thursday: 'jueves',
      DateTime.friday: 'viernes',
      DateTime.saturday: 'sábado',
      DateTime.sunday: 'domingo',
    };
    return labels[weekday] ?? 'día desconocido';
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

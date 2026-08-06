import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../injection/injection.dart';
import '../../../appointments/data/models/appointment_model.dart';
import '../../../appointments/data/repositories/appointment_repository.dart';
import '../../../barber/data/models/barber_model.dart';
import '../../../barber/data/repositories/barber_repository.dart';

class BarberStatsPage extends StatelessWidget {
  const BarberStatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appointmentRepo = getIt<AppointmentRepository>();
    final barberRepo = getIt<BarberRepository>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Estadísticas de Barberos'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin'),
        ),
      ),
      body: StreamBuilder<List<BarberModel>>(
        stream: barberRepo.watchBarbers(),
        builder: (context, barberSnap) {
          if (!barberSnap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final barbers = barberSnap.data!;
          if (barbers.isEmpty) {
            return Center(
              child: Text('No hay barberos registrados',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.5))),
            );
          }

          return StreamBuilder<List<AppointmentModel>>(
            stream: appointmentRepo.watchAllAppointments(),
            builder: (context, appSnap) {
              if (!appSnap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final allAppointments = appSnap.data!;

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: barbers.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (context, i) {
                  final barber = barbers[i];
                  final barberApps = allAppointments
                      .where((a) => a.barberId == barber.id)
                      .toList();

                  final completed = barberApps
                      .where(
                          (a) => a.status == AppConstants.appointmentCompleted)
                      .toList();

                  final totalIncome = completed.fold<double>(
                      0, (sum, a) => sum + a.servicePrice);

                  final totalCount = barberApps.length;
                  final successRate = totalCount == 0
                      ? 0.0
                      : (completed.length / totalCount) * 100;

                  return _BarberPerformanceCard(
                    barber: barber,
                    totalAppointments: totalCount,
                    completedAppointments: completed.length,
                    income: totalIncome,
                    successRate: successRate,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _BarberPerformanceCard extends StatelessWidget {
  final BarberModel barber;
  final int totalAppointments;
  final int completedAppointments;
  final double income;
  final double successRate;

  const _BarberPerformanceCard({
    required this.barber,
    required this.totalAppointments,
    required this.completedAppointments,
    required this.income,
    required this.successRate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF3D3D3D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                backgroundImage: barber.photoUrl != null
                    ? NetworkImage(barber.photoUrl!)
                    : null,
                child: barber.photoUrl == null
                    ? const Icon(Icons.person, color: AppTheme.primaryColor)
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(barber.name,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
                    const SizedBox(height: 2),
                    Text(barber.specialty,
                        style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.5))),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${successRate.toStringAsFixed(0)}% Efectividad',
                  style: const TextStyle(
                      color: AppTheme.primaryColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _metricBox('Citas Atendidas', '$completedAppointments / $totalAppointments'),
              const SizedBox(width: 10),
              _metricBox('Ingresos Generados', 'S/ ${income.toStringAsFixed(0)}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricBox(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF222222),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5), fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

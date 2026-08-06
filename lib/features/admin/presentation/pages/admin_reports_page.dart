import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../injection/injection.dart';
import '../../../appointments/data/models/appointment_model.dart';
import '../../../appointments/data/repositories/appointment_repository.dart';

class AdminReportsPage extends StatefulWidget {
  const AdminReportsPage({super.key});

  @override
  State<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends State<AdminReportsPage> {
  // 0 = Últimos 7 días, 1 = Últimos 30 días, 2 = Todo el año
  int _selectedFilter = 0;

  @override
  Widget build(BuildContext context) {
    final repo = getIt<AppointmentRepository>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reportes Avanzados'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin'),
        ),
      ),
      body: StreamBuilder<List<AppointmentModel>>(
        stream: repo.watchAllAppointments(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final allAppointments = snapshot.data!;
          final filtered = _filterAppointments(allAppointments);
          final completed = filtered
              .where((a) => a.status == AppConstants.appointmentCompleted)
              .toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── Selector de Rango de Fechas ──
              _buildPeriodFilter(),
              const SizedBox(height: 20),

              // ── KPI Cards ──
              _buildKpiSection(filtered, completed),
              const SizedBox(height: 24),

              // ── Gráfica 1: Ingresos por Día (Bar Chart) ──
              _buildChartCard(
                title: 'Ingresos por Día (S/)',
                subtitle: 'Basado en citas completadas',
                child: SizedBox(
                  height: 220,
                  child: _IncomeBarChart(completedAppointments: completed),
                ),
              ),
              const SizedBox(height: 20),

              // ── Gráfica 2: Servicios Más Populares (Pie Chart) ──
              _buildChartCard(
                title: 'Servicios Más Demandados',
                subtitle: 'Distribución de servicios solicitados',
                child: SizedBox(
                  height: 220,
                  child: _ServicesPieChart(appointments: filtered),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<AppointmentModel> _filterAppointments(List<AppointmentModel> list) {
    final now = DateTime.now();
    if (_selectedFilter == 0) {
      final startDate = now.subtract(const Duration(days: 7));
      return list.where((a) => a.dateTime.isAfter(startDate)).toList();
    } else if (_selectedFilter == 1) {
      final startDate = now.subtract(const Duration(days: 30));
      return list.where((a) => a.dateTime.isAfter(startDate)).toList();
    } else {
      return list.where((a) => a.dateTime.year == now.year).toList();
    }
  }

  Widget _buildPeriodFilter() {
    return SegmentedButton<int>(
      segments: const [
        ButtonSegment(value: 0, label: Text('7 Días')),
        ButtonSegment(value: 1, label: Text('30 Días')),
        ButtonSegment(value: 2, label: Text('Este Año')),
      ],
      selected: {_selectedFilter},
      onSelectionChanged: (set) => setState(() => _selectedFilter = set.first),
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppTheme.primaryColor;
          }
          return AppTheme.surfaceColor;
        }),
      ),
    );
  }

  Widget _buildKpiSection(
      List<AppointmentModel> total, List<AppointmentModel> completed) {
    final totalIncome =
        completed.fold<double>(0, (sum, a) => sum + a.servicePrice);

    return Row(
      children: [
        Expanded(
          child: _kpiCard(
            'Ingresos',
            'S/ ${totalIncome.toStringAsFixed(0)}',
            Icons.monetization_on,
            AppTheme.primaryColor,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _kpiCard(
            'Citas Atendidas',
            '${completed.length} / ${total.length}',
            Icons.check_circle_outline,
            AppTheme.successColor,
          ),
        ),
      ],
    );
  }

  Widget _kpiCard(
      String title, String value, IconData icon, Color accentColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF3D3D3D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accentColor, size: 24),
          const SizedBox(height: 10),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(title,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5), fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildChartCard(
      {required String title,
      required String subtitle,
      required Widget child}) {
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
          Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold)),
          Text(subtitle,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5), fontSize: 12)),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

class _IncomeBarChart extends StatelessWidget {
  final List<AppointmentModel> completedAppointments;

  const _IncomeBarChart({required this.completedAppointments});

  @override
  Widget build(BuildContext context) {
    if (completedAppointments.isEmpty) {
      return Center(
        child: Text('Sin ingresos registrados en este período',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.4))),
      );
    }

    final dailyIncome = <int, double>{};
    for (final a in completedAppointments) {
      final day = a.dateTime.weekday;
      dailyIncome[day] = (dailyIncome[day] ?? 0) + a.servicePrice;
    }

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: (dailyIncome.values.isEmpty
                ? 100
                : dailyIncome.values.reduce((a, b) => a > b ? a : b)) *
            1.2,
        barTouchData: BarTouchData(enabled: true),
        titlesData: FlTitlesData(
          show: true,
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (val, meta) => Text('S/${val.toInt()}',
                  style: const TextStyle(color: Colors.white38, fontSize: 10)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, meta) {
                const days = ['Lu', 'Ma', 'Mi', 'Ju', 'Vi', 'Sá', 'Do'];
                final idx = val.toInt() - 1;
                if (idx >= 0 && idx < days.length) {
                  return Text(days[idx],
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 12));
                }
                return const Text('');
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(7, (i) {
          final dayNum = i + 1;
          final amount = dailyIncome[dayNum] ?? 0;
          return BarChartGroupData(
            x: dayNum,
            barRods: [
              BarChartRodData(
                toY: amount,
                color: AppTheme.primaryColor,
                width: 16,
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _ServicesPieChart extends StatelessWidget {
  final List<AppointmentModel> appointments;

  const _ServicesPieChart({required this.appointments});

  @override
  Widget build(BuildContext context) {
    if (appointments.isEmpty) {
      return Center(
        child: Text('Sin datos de servicios en este período',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.4))),
      );
    }

    final counts = <String, int>{};
    for (final a in appointments) {
      counts[a.serviceName] = (counts[a.serviceName] ?? 0) + 1;
    }

    final colors = [
      AppTheme.primaryColor,
      AppTheme.secondaryColor,
      AppTheme.successColor,
      AppTheme.warningColor,
      Colors.purpleAccent,
    ];

    int colorIdx = 0;
    final sections = counts.entries.map((e) {
      final color = colors[colorIdx % colors.length];
      colorIdx++;
      return PieChartSectionData(
        value: e.value.toDouble(),
        title: '${e.value}',
        color: color,
        radius: 40,
        titleStyle: const TextStyle(
            fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: PieChart(PieChartData(sections: sections)),
        ),
        Expanded(
          flex: 3,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: counts.entries.map((e) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                          shape: BoxShape.circle, color: AppTheme.primaryColor),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('${e.key} (${e.value})',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12)),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

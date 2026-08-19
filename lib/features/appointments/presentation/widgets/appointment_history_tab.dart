import 'package:flutter/material.dart';
import '../../../../config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/appointment_status_ui.dart';
import '../../data/models/appointment_model.dart';
import '../../data/repositories/appointment_repository.dart';

/// Widget que muestra el historial de citas pasadas del cliente.
/// Incluye resumen estadístico (total citas, gasto total, servicio frecuente)
/// y filtro por mes para facilitar la consulta.
class AppointmentHistoryTab extends StatefulWidget {
  final String clientId;
  final AppointmentRepository repo;

  const AppointmentHistoryTab({
    super.key,
    required this.clientId,
    required this.repo,
  });

  @override
  State<AppointmentHistoryTab> createState() => _AppointmentHistoryTabState();
}

class _AppointmentHistoryTabState extends State<AppointmentHistoryTab> {
  // null = "Todos los meses"
  DateTime? _selectedMonth;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AppointmentModel>>(
      stream: widget.repo.watchClientHistory(widget.clientId),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Text(
              'No se pudo cargar el historial.',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
            ),
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final allHistory = snap.data!;

        if (allHistory.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.history,
                    size: 64, color: Colors.white.withValues(alpha: 0.2)),
                const SizedBox(height: 16),
                Text('Aún no tienes historial',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5))),
              ],
            ),
          );
        }

        // Filtrar por mes seleccionado
        final filtered = _selectedMonth == null
            ? allHistory
            : allHistory.where((a) =>
                a.dateTime.year == _selectedMonth!.year &&
                a.dateTime.month == _selectedMonth!.month).toList();

        // Estadísticas del historial filtrado
        final completed =
            filtered.where((a) => a.status == AppConstants.appointmentCompleted);
        final totalGasto =
            completed.fold<double>(0, (sum, a) => sum + a.servicePrice);
        final serviceCounts = <String, int>{};
        for (final a in completed) {
          serviceCounts[a.serviceName] =
              (serviceCounts[a.serviceName] ?? 0) + 1;
        }
        String? topService;
        if (serviceCounts.isNotEmpty) {
          topService = serviceCounts.entries
              .reduce((a, b) => a.value >= b.value ? a : b)
              .key;
        }

        // Meses disponibles para el filtro
        final months = <DateTime>{};
        for (final a in allHistory) {
          months.add(DateTime(a.dateTime.year, a.dateTime.month));
        }
        final sortedMonths = months.toList()
          ..sort((a, b) => b.compareTo(a));

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Filtro de mes ──
            _buildMonthFilter(sortedMonths),
            const SizedBox(height: 16),

            // ── Resumen estadístico ──
            _buildSummaryCard(
              totalCitas: filtered.length,
              citasCompletadas: completed.length,
              gastoTotal: totalGasto,
              servicioFrecuente: topService,
            ),
            const SizedBox(height: 20),

            // ── Lista de citas ──
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Center(
                  child: Text('Sin citas en este período',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.4))),
                ),
              )
            else
              ...filtered.map((a) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _HistoryCard(appointment: a),
                  )),
          ],
        );
      },
    );
  }

  Widget _buildMonthFilter(List<DateTime> months) {
    final items = <DropdownMenuItem<DateTime?>>[
      const DropdownMenuItem(value: null, child: Text('Todos los meses')),
      ...months.map((m) {
        final label = _monthName(m.month, m.year);
        return DropdownMenuItem(value: m, child: Text(label));
      }),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF3D3D3D)),
      ),
      child: DropdownButton<DateTime?>(
        value: _selectedMonth,
        items: items,
        onChanged: (v) => setState(() => _selectedMonth = v),
        isExpanded: true,
        dropdownColor: AppTheme.surfaceColor,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        underline: const SizedBox(),
        icon: const Icon(Icons.filter_list, color: AppTheme.primaryColor),
      ),
    );
  }

  Widget _buildSummaryCard({
    required int totalCitas,
    required int citasCompletadas,
    required double gastoTotal,
    String? servicioFrecuente,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryColor.withValues(alpha: 0.2),
            AppTheme.surfaceColor,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Resumen',
              style: TextStyle(
                  color: AppTheme.primaryColor,
                  fontSize: 16,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          Row(
            children: [
              _statBadge(Icons.event_available, '$citasCompletadas',
                  'Completadas'),
              const SizedBox(width: 12),
              _statBadge(Icons.event_busy,
                  '${totalCitas - citasCompletadas}', 'Canceladas'),
              const SizedBox(width: 12),
              _statBadge(Icons.payments,
                  'S/${gastoTotal.toStringAsFixed(0)}', 'Gasto total'),
            ],
          ),
          if (servicioFrecuente != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.star, size: 16, color: AppTheme.primaryColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('Servicio favorito: $servicioFrecuente',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 13)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _statBadge(IconData icon, String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Colors.white54, size: 20),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold)),
          Text(label,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5), fontSize: 11)),
        ],
      ),
    );
  }

  String _monthName(int month, int year) {
    const names = [
      '', 'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun',
      'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic',
    ];
    return '${names[month]} $year';
  }
}

/// Tarjeta individual de una cita en el historial.
class _HistoryCard extends StatelessWidget {
  final AppointmentModel appointment;

  const _HistoryCard({required this.appointment});

  @override
  Widget build(BuildContext context) {
    final d = appointment.dateTime;
    final dateLabel =
        '${d.day}/${d.month}/${d.year}  •  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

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
          Row(
            children: [
              Expanded(
                child: Text(appointment.serviceName,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ),
              AppointmentStatusUI.badge(appointment.status),
            ],
          ),
          const SizedBox(height: 8),
          _row(Icons.person, appointment.barberName),
          if (appointment.branchName != null)
            _row(Icons.store, appointment.branchName!),
          _row(Icons.calendar_today, dateLabel),
          _row(Icons.payments,
              'S/ ${appointment.servicePrice.toStringAsFixed(2)}'),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.white38),
          const SizedBox(width: 8),
          Text(text,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/app_theme.dart';
import '../../../../injection/injection.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../data/models/points_model.dart';
import '../../data/models/rewards_model.dart';
import '../../data/repositories/loyalty_repository.dart';

class LoyaltyPage extends StatelessWidget {
  const LoyaltyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = getIt<LoyaltyRepository>();
    final authState = context.read<AuthBloc>().state;

    if (authState is! AuthAuthenticated) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final userId = authState.user.uid;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mis Puntos y Recompensas'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.go('/home'),
          ),
          bottom: const TabBar(
            indicatorColor: AppTheme.primaryColor,
            labelColor: AppTheme.primaryColor,
            unselectedLabelColor: Colors.white54,
            tabs: [
              Tab(icon: Icon(Icons.card_giftcard), text: 'Recompensas'),
              Tab(icon: Icon(Icons.history), text: 'Movimientos'),
            ],
          ),
        ),
        body: Column(
          children: [
            // ── Tarjeta Dorada de Puntos ──
            _PointsHeader(userId: userId, repo: repo),

            Expanded(
              child: TabBarView(
                children: [
                  _RewardsTab(repo: repo),
                  _HistoryTab(userId: userId, repo: repo),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PointsHeader extends StatelessWidget {
  final String userId;
  final LoyaltyRepository repo;

  const _PointsHeader({required this.userId, required this.repo});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: repo.watchUserPoints(userId),
      builder: (context, snapshot) {
        final points = snapshot.data ?? 0;

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFD4AF37), Color(0xFF85581A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFD4AF37).withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 6),
              )
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('BarberTurno Club',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          letterSpacing: 1.1)),
                  Icon(Icons.stars, color: Colors.white, size: 28),
                ],
              ),
              const SizedBox(height: 12),
              Text('$points pts',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('Acumulas 1 punto por cada S/ 1.00 de consumo',
                  style: TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        );
      },
    );
  }
}

class _RewardsTab extends StatelessWidget {
  final LoyaltyRepository repo;

  const _RewardsTab({required this.repo});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<RewardsModel>>(
      stream: repo.watchAvailableRewards(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final rewards = snapshot.data!;
        if (rewards.isEmpty) {
          return Center(
            child: Text('No hay recompensas activas por ahora',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.5))),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: rewards.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            final r = rewards[i];
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF3D3D3D)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.card_giftcard,
                        color: AppTheme.primaryColor),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.name,
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                        const SizedBox(height: 2),
                        Text(r.description,
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.6))),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text('${r.pointsCost} pts',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _HistoryTab extends StatelessWidget {
  final String userId;
  final LoyaltyRepository repo;

  const _HistoryTab({required this.userId, required this.repo});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<PointsModel>>(
      stream: repo.watchPointsHistory(userId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final logs = snapshot.data!;
        if (logs.isEmpty) {
          return Center(
            child: Text('Aún no tienes movimientos de puntos',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.5))),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: logs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            final item = logs[i];
            final d = item.createdAt;
            final dateStr = '${d.day}/${d.month}/${d.year}';

            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF3D3D3D)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.add_circle_outline,
                      color: AppTheme.successColor, size: 28),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.reason,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                        const SizedBox(height: 2),
                        Text(dateStr,
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.5))),
                      ],
                    ),
                  ),
                  Text('+${item.pointsEarned} pts',
                      style: const TextStyle(
                          color: AppTheme.successColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16)),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

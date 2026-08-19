import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../injection/injection.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../data/models/points_model.dart';
import '../../data/models/rewards_model.dart';
import '../../data/repositories/loyalty_repository.dart';

class LoyaltyPage extends StatefulWidget {
  const LoyaltyPage({super.key});

  @override
  State<LoyaltyPage> createState() => _LoyaltyPageState();
}

class _LoyaltyPageState extends State<LoyaltyPage> {
  final LoyaltyRepository _repo = getIt<LoyaltyRepository>();
  Future<void>? _syncFuture;
  String? _currentUserId;

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;

    if (authState is! AuthAuthenticated) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final userId = authState.user.uid;
    if (_currentUserId != userId) {
      _currentUserId = userId;
      _syncFuture = _repo.syncUserPointsCache(userId);
    }

    return FutureBuilder<void>(
      future: _syncFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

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
                _PointsHeader(userId: userId, repo: _repo),
                Expanded(
                  child: TabBarView(
                    children: [
                      _RewardsTab(userId: userId, repo: _repo),
                      _HistoryTab(userId: userId, repo: _repo),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
        final needed = AppConstants.pointsNeededForFreeHaircut;
        final freeHaircuts = points ~/ needed;
        final remainder = points % needed;
        final progressValue = points == 0
            ? 0.0
            : (remainder == 0 ? 1.0 : remainder / needed);

        final rewardText = points == 0
            ? '$needed pts para el primer corte gratis'
            : freeHaircuts > 0
                ? remainder == 0
                    ? '$freeHaircuts corte${freeHaircuts == 1 ? '' : 's'} gratis disponible${freeHaircuts == 1 ? '' : 's'}'
                    : '$freeHaircuts corte${freeHaircuts == 1 ? '' : 's'} gratis disponible${freeHaircuts == 1 ? '' : 's'} · $remainder pts para el siguiente'
                : '${needed - remainder} pts para el próximo corte gratis';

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
                  Text(
                    'BarberTurno Club',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      letterSpacing: 1.1,
                    ),
                  ),
                  Icon(Icons.stars, color: Colors.white, size: 28),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '$points pts',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Acumulas 20 pts por cada servicio atendido',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 4),
              const Text(
                '5 servicios = 100 pts = 1 corte gratis',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progressValue,
                  minHeight: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.15),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFFFFF1A8),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                rewardText,
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RewardsTab extends StatefulWidget {
  final String userId;
  final LoyaltyRepository repo;

  const _RewardsTab({required this.userId, required this.repo});

  @override
  State<_RewardsTab> createState() => _RewardsTabState();
}

class _RewardsTabState extends State<_RewardsTab> {
  final Set<String> _redeemingRewardIds = <String>{};

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: widget.repo.watchUserPoints(widget.userId),
      builder: (context, pointsSnapshot) {
        final currentPoints = pointsSnapshot.data ?? 0;

        return StreamBuilder<List<RewardsModel>>(
          stream: widget.repo.watchAvailableRewards(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final rewards = snapshot.data!;
            final fallbackReward = RewardsModel(
              id: 'free-haircut-fallback',
              name: 'Corte gratis BarberTurno',
              description: 'Canje automático de 100 pts por 1 corte gratis.',
              pointsCost: AppConstants.pointsNeededForFreeHaircut,
              isActive: true,
            );
            final visibleRewards = rewards.any(
                  (r) => r.pointsCost == AppConstants.pointsNeededForFreeHaircut,
                )
                ? rewards
                : [fallbackReward, ...rewards];

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (rewards.isEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF3D3D3D)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline,
                            color: AppTheme.primaryColor),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'No hay recompensas activas por ahora. Solo se muestra el canje base de BarberTurno.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                ...visibleRewards.map(
                  (reward) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildRewardCard(
                      context,
                      reward: reward,
                      currentPoints: currentPoints,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildRewardCard(
    BuildContext context, {
    required RewardsModel reward,
    required int currentPoints,
  }) {
    final isRedeeming = _redeemingRewardIds.contains(reward.id);
    final canRedeem = currentPoints >= reward.pointsCost && !isRedeeming;
    final missingPoints = reward.pointsCost - currentPoints;
    final statusText = isRedeeming
        ? 'Procesando canje...'
        : canRedeem
            ? 'Disponible para canjear'
            : 'Te faltan $missingPoints pts';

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
            child: const Icon(
              Icons.card_giftcard,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reward.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  reward.description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 12,
                    color: canRedeem ? AppTheme.successColor : AppTheme.errorColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${reward.pointsCost} pts',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: canRedeem
                    ? () => _redeemReward(context, reward)
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.successColor,
                  disabledBackgroundColor: Colors.white24,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(isRedeeming ? 'Canjeando...' : 'Canjear'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _redeemReward(
    BuildContext context,
    RewardsModel reward,
  ) async {
    final shouldRedeem = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: AppTheme.surfaceColor,
            title: Text(
              'Canjear ${reward.name}',
              style: const TextStyle(color: Colors.white),
            ),
            content: Text(
              'Se descontarán ${reward.pointsCost} pts de tu saldo para reclamar esta recompensa.',
              style: const TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text(
                  'Canjear',
                  style: TextStyle(color: AppTheme.primaryColor),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (!shouldRedeem) return;

    final requestId =
        '${reward.id}_${DateTime.now().microsecondsSinceEpoch}';
    setState(() {
      _redeemingRewardIds.add(reward.id);
    });

    try {
      await widget.repo.redeemReward(
        uid: widget.userId,
        reward: reward,
        requestId: requestId,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Recompensa "${reward.name}" canjeada con éxito.'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _redeemingRewardIds.remove(reward.id);
        });
      }
    }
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
            child: Text(
              'Aún no tienes movimientos de puntos',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
            ),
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
            final isRedemption = item.pointsEarned < 0;
            final pointsLabel =
                isRedemption ? '${item.pointsEarned} pts' : '+${item.pointsEarned} pts';
            final iconColor = isRedemption
                ? AppTheme.errorColor
                : AppTheme.successColor;
            final icon = isRedemption
                ? Icons.remove_circle_outline
                : Icons.add_circle_outline;

            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF3D3D3D)),
              ),
              child: Row(
                children: [
                  Icon(icon, color: iconColor, size: 28),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.reason,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateStr,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    pointsLabel,
                    style: TextStyle(
                      color: iconColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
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

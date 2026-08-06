import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/app_theme.dart';
import '../../../../injection/injection.dart';
import '../../data/models/promotion_model.dart';
import '../../data/repositories/promotion_repository.dart';

class ManagePromotionsPage extends StatelessWidget {
  const ManagePromotionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = getIt<PromotionRepository>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Promociones y Cupones'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin'),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Nuevo Cupón', style: TextStyle(color: Colors.white)),
        onPressed: () => _showPromoDialog(context, repo),
      ),
      body: StreamBuilder<List<PromotionModel>>(
        stream: repo.watchAllPromotions(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final promos = snapshot.data!;
          if (promos.isEmpty) {
            return Center(
              child: Text(
                'No hay cupones registrados',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: promos.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final promo = promos[i];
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
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.local_offer, color: AppTheme.primaryColor),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            promo.code,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Descuento: ${promo.discountPercentage.toInt()}%',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.successColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: promo.isActive,
                      activeThumbColor: AppTheme.primaryColor,
                      onChanged: (val) => repo.togglePromotionStatus(promo.id, val),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showPromoDialog(BuildContext context, PromotionRepository repo) {
    final codeCtrl = TextEditingController();
    final discountCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Text('Crear Cupón', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codeCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Código del Cupón (ej. CORTE20)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: discountCtrl,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Porcentaje de Descuento (%)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (codeCtrl.text.isNotEmpty && discountCtrl.text.isNotEmpty) {
                final disc = double.tryParse(discountCtrl.text) ?? 0;
                await repo.addPromotion(PromotionModel(
                  id: '',
                  code: codeCtrl.text.toUpperCase(),
                  discountPercentage: disc,
                  validUntil: DateTime.now().add(const Duration(days: 30)),
                ));
                if (ctx.mounted) Navigator.pop(ctx);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}

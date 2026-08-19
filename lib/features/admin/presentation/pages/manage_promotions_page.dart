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
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _sectionCard(
                icon: Icons.verified,
                title: 'Promociones de fidelidad',
                subtitle:
                    'La idea es que el cliente acumule 5 servicios completados y obtenga 1 servicio gratis. Esto se puede automatizar más adelante como regla de negocio.',
              ),
              const SizedBox(height: 12),
              _sectionCard(
                icon: Icons.local_offer,
                title: 'Cupones por campaña',
                subtitle:
                    'Para fechas especiales como Navidad, Día de la Juventud o cumpleaños. El admin activa el cupón y el cliente lo ingresa al reservar.',
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text(
                    'Cupones activos',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                  const Spacer(),
                  Text(
                    '${promos.length} registrados',
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.5)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (promos.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 32),
                  child: Center(
                    child: Text(
                      'No hay cupones registrados',
                      style:
                          TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                    ),
                  ),
                )
              else
                ...promos.map((promo) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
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
                                color:
                                    AppTheme.primaryColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.local_offer,
                                  color: AppTheme.primaryColor),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    promo.name.isEmpty ? promo.code : promo.name,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Código: ${promo.code}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white70,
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
                                  const SizedBox(height: 2),
                                  Text(
                                    'Válido hasta: ${promo.validUntil.day}/${promo.validUntil.month}/${promo.validUntil.year}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.white.withValues(alpha: 0.55),
                                    ),
                                  ),
                                  if (promo.notes.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      promo.notes,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.white.withValues(alpha: 0.55),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Switch(
                              value: promo.isActive,
                              activeThumbColor: AppTheme.primaryColor,
                              onChanged: (val) =>
                                  repo.togglePromotionStatus(promo.id, val),
                            ),
                          ],
                        ),
                      ),
                    )),
            ],
          );
        },
      ),
    );
  }

  void _showPromoDialog(BuildContext context, PromotionRepository repo) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final discountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    bool appliesToAllServices = true;
    DateTime selectedDate = DateTime.now().add(const Duration(days: 30));

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          title:
              const Text('Crear Cupón', style: TextStyle(color: Colors.white)),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la campaña',
                    hintText: 'Navidad 2026, Día de la Juventud, Cumpleaños...',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Ingresa un nombre' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: codeCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Código del cupón',
                    hintText: 'CORTE20',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Ingresa un código'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: discountCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Porcentaje de descuento (%)',
                  ),
                  validator: (v) {
                    final val = double.tryParse(v ?? '');
                    if (val == null || val <= 0 || val >= 100) {
                      return 'Ingresa un porcentaje válido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Vigencia',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (picked != null) {
                          setState(() => selectedDate = picked);
                        }
                      },
                      child: const Text('Elegir fecha'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: notesCtrl,
                  maxLines: 2,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Notas o condición',
                    hintText:
                        'Ej: requiere DNI físico para validar cumpleaños',
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile.adaptive(
                  value: appliesToAllServices,
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppTheme.primaryColor,
                  title: const Text(
                    'Aplica a todos los servicios',
                    style: TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    'Déjalo activo para cumpleaños, Navidad o campañas generales.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 12,
                    ),
                  ),
                  onChanged: (value) {
                    setState(() => appliesToAllServices = value);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                await repo.addPromotion(PromotionModel(
                  id: '',
                  name: nameCtrl.text.trim(),
                  code: codeCtrl.text.trim().toUpperCase(),
                  discountPercentage: double.parse(discountCtrl.text.trim()),
                  validUntil: selectedDate,
                  notes: notesCtrl.text.trim(),
                  appliesToAllServices: appliesToAllServices,
                ));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF3D3D3D)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppTheme.primaryColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.62),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

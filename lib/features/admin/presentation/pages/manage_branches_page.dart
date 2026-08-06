import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/app_theme.dart';
import '../../../../injection/injection.dart';
import '../../data/models/branch_model.dart';
import '../../data/repositories/branch_repository.dart';

class ManageBranchesPage extends StatelessWidget {
  const ManageBranchesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = getIt<BranchRepository>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sucursales (Pampas - Tayacaja)'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin'),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Nueva Sede en Pampas', style: TextStyle(color: Colors.white)),
        onPressed: () => _showBranchDialog(context, repo),
      ),
      body: StreamBuilder<List<BranchModel>>(
        stream: repo.watchAllBranches(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final branches = snapshot.data!;
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: branches.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final branch = branches[i];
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
                      child: const Icon(Icons.store, color: AppTheme.primaryColor),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            branch.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            branch.address,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                          ),
                          if (branch.phone.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Teléf: ${branch.phone}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ]
                        ],
                      ),
                    ),
                    Switch(
                      value: branch.isActive,
                      activeThumbColor: AppTheme.primaryColor,
                      onChanged: (val) => repo.toggleBranchStatus(branch.id, val),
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

  void _showBranchDialog(BuildContext context, BranchRepository repo) {
    final nameCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Text('Agregar Sede en Pampas', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Nombre de la Sede (ej. Sede Barrio Yanamachay)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: addressCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Dirección en Pampas',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Teléfono de contacto',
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
              if (nameCtrl.text.isNotEmpty && addressCtrl.text.isNotEmpty) {
                await repo.addBranch(BranchModel(
                  id: '',
                  name: nameCtrl.text,
                  address: addressCtrl.text,
                  phone: phoneCtrl.text,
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

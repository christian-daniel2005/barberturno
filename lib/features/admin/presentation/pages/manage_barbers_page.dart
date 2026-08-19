import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/app_theme.dart';
import '../../../../injection/injection.dart';
import '../../../barber/data/models/barber_model.dart';
import '../../../barber/presentation/bloc/barber_bloc.dart';
import '../../../barber/presentation/bloc/barber_event.dart';
import '../../../barber/presentation/bloc/barber_state.dart';

class ManageBarbersPage extends StatelessWidget {
  const ManageBarbersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<BarberBloc>()..add(LoadBarbers()),
      child: const _ManageBarbersView(),
    );
  }
}

class _ManageBarbersView extends StatelessWidget {
  const _ManageBarbersView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestión de personal'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin'),
        ),
      ),
      body: BlocConsumer<BarberBloc, BarberState>(
        listenWhen: (_, current) => current is BarberFeedback,
        listener: (context, state) {
          if (state is BarberFeedback) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor:
                    state.isError ? AppTheme.errorColor : AppTheme.successColor,
              ),
            );
          }
        },
        buildWhen: (_, current) =>
            current is BarberLoaded ||
            current is BarberLoading ||
            current is BarberError,
        builder: (context, state) {
          if (state is BarberLoading || state is BarberInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is BarberError) {
            return Center(
                child: Text(state.message,
                    style: const TextStyle(color: Colors.white70)));
          }
          if (state is BarberLoaded) {
            if (state.barbers.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'No hay personal todavía.\nSolo el admin puede crearlo desde este panel.',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                  ),
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.barbers.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final b = state.barbers[i];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF3D3D3D)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor:
                            AppTheme.primaryColor.withValues(alpha: 0.2),
                        child: Text(
                          b.name.isNotEmpty ? b.name[0].toUpperCase() : '?',
                          style: const TextStyle(
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.name,
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white)),
                            const SizedBox(height: 2),
                            Text(b.specialty.isEmpty ? 'Barbero' : b.specialty,
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.primaryColor)),
                            if (b.phone.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text('Teléfono: ${b.phone}',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white54)),
                            ],
                          ],
                        ),
                      ),
                      Switch(
                        value: b.isActive,
                        activeThumbColor: AppTheme.primaryColor,
                        onChanged: (v) => context
                            .read<BarberBloc>()
                            .add(ToggleBarberActive(b.id, v)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit,
                            color: AppTheme.primaryColor),
                        onPressed: () => _openBarberForm(context, barber: b),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete,
                            color: AppTheme.errorColor),
                        onPressed: () => _confirmRemove(context, b),
                      ),
                    ],
                  ),
                );
              },
            );
          }
          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: Builder(
        builder: (context) => FloatingActionButton.extended(
          backgroundColor: AppTheme.primaryColor,
          onPressed: () => _openBarberForm(context),
          icon: const Icon(Icons.person_add, color: Colors.white),
          label: const Text('Agregar', style: TextStyle(color: Colors.white)),
        ),
      ),
    );
  }

  void _confirmRemove(BuildContext context, BarberModel b) {
    final bloc = context.read<BarberBloc>();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title:
            const Text('Quitar personal', style: TextStyle(color: Colors.white)),
        content: Text(
            '¿Quitar a "${b.name}" como personal? Volverá a ser cliente.',
            style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              bloc.add(RemoveBarber(b.id));
              Navigator.pop(dialogContext);
            },
            child: const Text('Quitar',
                style: TextStyle(color: AppTheme.errorColor)),
          ),
        ],
      ),
    );
  }

  Future<void> _openBarberForm(
    BuildContext context, {
    BarberModel? barber,
  }) async {
    final bloc = context.read<BarberBloc>();
    final isEditing = barber != null;
    final fullNameCtrl = TextEditingController(text: barber?.name ?? '');
    final emailCtrl = TextEditingController(text: barber?.email ?? '');
    final phoneCtrl = TextEditingController(text: barber?.phone ?? '');
    final passwordCtrl = TextEditingController();
    final confirmPasswordCtrl = TextEditingController();
    final specialtyCtrl = TextEditingController(text: barber?.specialty ?? '');
    final formKey = GlobalKey<FormState>();
    var obscurePassword = true;
    var obscureConfirmPassword = true;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      isEditing ? 'Editar personal' : 'Crear personal',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                  const SizedBox(height: 6),
                  Text(
                    isEditing
                        ? 'Actualiza los datos del personal desde el panel del admin.'
                        : 'Esta acción es exclusiva del admin. El personal no se registra por su cuenta como un cliente.',
                    style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.5)),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: fullNameCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Nombre completo',
                      labelStyle: TextStyle(color: Colors.white60),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Ingresa el nombre' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    enabled: !isEditing,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Correo electrónico',
                      labelStyle: const TextStyle(color: Colors.white60),
                      helperText: isEditing
                          ? 'No se puede cambiar desde este panel'
                          : null,
                      helperStyle: const TextStyle(color: Colors.white54),
                    ),
                    validator: (v) {
                      if (isEditing) return null;
                      if (v == null || v.trim().isEmpty) return 'Ingresa el correo';
                      if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                          .hasMatch(v.trim())) {
                        return 'Correo no válido';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(9),
                    ],
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Teléfono',
                      labelStyle: TextStyle(color: Colors.white60),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Ingresa el teléfono';
                      }
                      if (!RegExp(r'^\d{9}$').hasMatch(v.trim())) {
                        return 'El teléfono debe tener exactamente 9 dígitos';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: passwordCtrl,
                    obscureText: obscurePassword,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Contraseña',
                      labelStyle: const TextStyle(color: Colors.white60),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: Colors.white54,
                        ),
                        onPressed: () => setSheetState(
                          () => obscurePassword = !obscurePassword,
                        ),
                      ),
                    ),
                    validator: (v) =>
                        (v == null || v.length < 6) ? 'Mínimo 6 caracteres' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: confirmPasswordCtrl,
                    obscureText: obscureConfirmPassword,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Confirmar contraseña',
                      labelStyle: const TextStyle(color: Colors.white60),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureConfirmPassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: Colors.white54,
                        ),
                        onPressed: () => setSheetState(
                          () => obscureConfirmPassword = !obscureConfirmPassword,
                        ),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Confirma la contraseña';
                      if (v != passwordCtrl.text) {
                        return 'Las contraseñas no coinciden';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: specialtyCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Especialidad (ej: Cortes clásicos)',
                      labelStyle: TextStyle(color: Colors.white60),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (!formKey.currentState!.validate()) return;
                        if (isEditing) {
                          bloc.add(UpdateBarber(
                            barber!.copyWith(
                              name: fullNameCtrl.text.trim(),
                              email: emailCtrl.text.trim().toLowerCase(),
                              phone: phoneCtrl.text.trim(),
                              specialty: specialtyCtrl.text.trim(),
                            ),
                          ));
                        } else {
                          bloc.add(CreateBarber(
                            fullName: fullNameCtrl.text.trim(),
                            email: emailCtrl.text.trim(),
                            phone: phoneCtrl.text.trim(),
                            password: passwordCtrl.text,
                            specialty: specialtyCtrl.text.trim(),
                          ));
                        }
                        Navigator.pop(sheetContext);
                      },
                      child: Text(
                        isEditing ? 'Guardar cambios' : 'Crear personal',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

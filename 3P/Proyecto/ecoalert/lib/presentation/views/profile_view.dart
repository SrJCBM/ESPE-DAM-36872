import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/entities/report_status.dart';
import '../viewmodels/auth_view_model.dart';
import '../viewmodels/notifications_view_model.dart';
import '../viewmodels/reports_view_model.dart';
import '../widgets/atoms/tags.dart';
import '../widgets/molecules/stat_box.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  Future<void> _signOut(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    final notifications = context.read<NotificationsViewModel>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text(
          'Los reportes por enviar se conservan en este dispositivo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await notifications.detachDevice();
    await auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().user;
    if (user == null) return const SizedBox.shrink();
    final notifications = context.watch<NotificationsViewModel>();
    final mine = context.watch<ReportsViewModel>().mine;
    int count(ReportStatus status) =>
        mine.where((report) => report.status == status).length;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: AppColors.greenDark,
                child: Text(
                  user.initials,
                  style: text.titleLarge?.copyWith(color: Colors.white),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name, style: text.titleLarge),
                    Text(user.email, style: text.bodySmall),
                    if (user.isAdmin) ...[
                      const SizedBox(height: 8),
                      const SoftTag(
                        label: 'Administrador',
                        icon: LucideIcons.shieldCheck,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          Text('Tus reportes', style: text.titleMedium),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final status in ReportStatus.values) ...[
                if (status.index > 0) const SizedBox(width: 8),
                StatBox(
                  value: count(status),
                  label: status.label,
                  tone: status.tone,
                ),
              ],
            ],
          ),
          const SizedBox(height: 26),
          Card(
            child: SwitchListTile(
              value: notifications.isEnabled,
              onChanged: notifications.setEnabled,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              title: Text('Avisos de estado', style: text.titleSmall),
              subtitle: Text(
                'Cuando un reporte tuyo se atiende o se resuelve.',
                style: text.bodySmall,
              ),
            ),
          ),
          const SizedBox(height: 28),
          OutlinedButton.icon(
            key: const Key('salir'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.redDark,
              side: const BorderSide(color: Color(0xFFFECACA)),
            ),
            onPressed: () => _signOut(context),
            icon: const Icon(LucideIcons.logOut, size: 18),
            label: const Text('Cerrar sesión'),
          ),
          const SizedBox(height: 22),
          Text(
            'Mapas y direcciones de colaboradores de OpenStreetMap.\n'
            'Detección con YOLO11 y LiteRT, entrenado con TACO.',
            textAlign: TextAlign.center,
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }
}

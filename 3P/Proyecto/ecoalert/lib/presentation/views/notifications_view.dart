import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../navigation/routes.dart';
import '../viewmodels/notifications_view_model.dart';
import '../widgets/molecules/notices.dart';

class NotificationsView extends StatelessWidget {
  const NotificationsView({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<NotificationsViewModel>();
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Avisos'),
        actions: [
          if (model.unread > 0)
            TextButton(
              onPressed: model.markAllAsRead,
              child: const Text('Marcar leídos'),
            ),
        ],
      ),
      body: model.items.isEmpty
          ? const EmptyState(
              icon: LucideIcons.bell,
              title: 'Sin avisos',
              message: 'Te avisaremos cuando un reporte tuyo cambie de estado.',
            )
          : ListView.separated(
              itemCount: model.items.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, index) {
                final item = model.items[index];
                return Material(
                  color: item.isRead ? AppColors.surface : AppColors.greenFaint,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    leading: Icon(
                      item.isRead ? LucideIcons.bell : LucideIcons.bellDot,
                      color: item.isRead
                          ? AppColors.muted
                          : AppColors.greenDark,
                      semanticLabel: item.isRead ? 'Leído' : 'Sin leer',
                    ),
                    title: Text(item.title, style: text.titleSmall),
                    subtitle: Text(
                      '${item.body}\n${Formatters.relative(item.createdAt)}',
                      style: text.bodySmall,
                    ),
                    onTap: () {
                      model.markAsRead(item);
                      final id = item.reportId;
                      if (id != null) context.push(Routes.report(id));
                    },
                  ),
                );
              },
            ),
    );
  }
}

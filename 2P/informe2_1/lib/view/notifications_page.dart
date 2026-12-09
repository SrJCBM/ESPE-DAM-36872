import 'package:material_ui/material_ui.dart';

import '../core/widgets/catalog_widgets.dart';
import '../viewmodel/cafeteria_viewmodel.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key, required this.model});

  final CafeteriaViewModel model;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final registered = model.pushRegistered;
    final notices = model.notices;
    final pushStatus = model.pushStatus;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionHeader(
          context,
          'Avisos recibidos',
          badge: notices.isEmpty ? null : '${notices.length}',
        ),
        Card(
          color: registered
              ? const Color(0xFFDCFCE7)
              : scheme.surfaceContainerHighest.withValues(alpha: 0.45),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: registered
                  ? const Color(0xFF166534)
                  : scheme.secondaryContainer,
              child: Icon(
                registered
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_paused_rounded,
                color: registered ? Colors.white : scheme.onSecondaryContainer,
              ),
            ),
            title: Text(
              pushStatus,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: registered ? const Color(0xFF14532D) : scheme.onSurface,
              ),
            ),
            subtitle: Text(
              registered
                  ? 'Recibirás alertas cuando tu pedido cambie de estado.'
                  : 'Estado del servicio de notificaciones push.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ),
        if (notices.isEmpty)
          emptyCard(
            context,
            Icons.notifications_none_rounded,
            'Aún no hay avisos recibidos en esta sesión.',
            'Cuando cocina actualice tus pedidos, los avisos aparecerán aquí.',
          ),
        for (final message in notices)
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                child: Icon(
                  Icons.local_cafe_rounded,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              title: Text(
                message.title ?? 'Aviso de cafetería',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(message.body ?? 'Pedido #${message.orderId}'),
            ),
          ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../core/widgets/catalog_widgets.dart';
import '../viewmodel/cafeteria_viewmodel.dart';
import '../model/order.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key, required this.model});

  final CafeteriaViewModel model;

  ({Color bg, Color fg, IconData icon}) _stageStyle(int stage) =>
      switch (stage) {
        0 => (
          bg: const Color(0xFFEAF1F6),
          fg: const Color(0xFF335061),
          icon: Icons.receipt_long_rounded,
        ),
        1 => (
          bg: const Color(0xFFFEF3C7),
          fg: const Color(0xFF9A3412),
          icon: Icons.local_fire_department_rounded,
        ),
        2 => (
          bg: const Color(0xFFDCFCE7),
          fg: const Color(0xFF166534),
          icon: Icons.check_circle_rounded,
        ),
        _ => (
          bg: const Color(0xFFF3F4F6),
          fg: const Color(0xFF4B5563),
          icon: Icons.done_all_rounded,
        ),
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final orders = model.orders;
    final staff = model.staff;
    final busy = model.busy;
    final scheme = theme.colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionHeader(
          context,
          staff ? 'Pedidos de cocina' : 'Mis pedidos',
          badge: orders.isEmpty ? null : '${orders.length}',
          trailing: IconButton.filledTonal(
            tooltip: 'Actualizar pedidos',
            onPressed: busy ? null : model.refreshOrders,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ),
        if (orders.isEmpty)
          emptyCard(
            context,
            Icons.receipt_long_outlined,
            'Aún no hay pedidos.',
            staff
                ? 'Los nuevos pedidos de los clientes aparecerán aquí.'
                : 'Cuando confirmes tu carrito, podrás seguir el estado aquí.',
          ),
        for (final order in orders)
          Builder(
            builder: (context) {
              final id = order.id;
              final status = order.status;
              final stage = order.stage.clamp(0, 3);
              final total = order.totalCents;
              final owner = order.owner;
              final items = order.items;
              final style = _stageStyle(stage);
              return Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pedido #$id · $status',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: style.bg,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            style.icon,
                                            size: 15,
                                            color: style.fg,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            status,
                                            style: theme.textTheme.labelMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                  color: style.fg,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (staff && owner != null)
                                      Text(
                                        'Cliente: $owner',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                              fontWeight: FontWeight.w500,
                                            ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (staff && stage < 3)
                            PopupMenuButton<int>(
                              tooltip: 'Cambiar estado del pedido $id',
                              enabled: !busy,
                              icon: const Icon(Icons.more_vert),
                              onSelected: (nextStage) =>
                                  model.advance(id, nextStage),
                              itemBuilder: (_) {
                                final next = stage + 1;
                                return [
                                  PopupMenuItem(
                                    value: next,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(_stageStyle(next).icon, size: 18),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            'Marcar como ${Order.stages[next].toLowerCase()}',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ];
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          for (var i = 0; i < Order.stages.length; i++)
                            Expanded(
                              child: Container(
                                height: 5,
                                margin: EdgeInsets.only(
                                  right: i < Order.stages.length - 1 ? 4 : 0,
                                ),
                                decoration: BoxDecoration(
                                  color: i <= stage
                                      ? style.fg
                                      : const Color(0xFFE5DED2),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      for (final item in items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            '${item.quantity} × ${item.name}',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      const Divider(height: 20),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total del pedido',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            priceBadge(context, total),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

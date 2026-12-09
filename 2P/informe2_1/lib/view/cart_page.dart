import 'package:material_ui/material_ui.dart';

import '../core/widgets/catalog_widgets.dart';
import '../viewmodel/cafeteria_viewmodel.dart';
import '../core/widgets/product_photo.dart';

class CartPage extends StatelessWidget {
  const CartPage({super.key, required this.model});

  final CafeteriaViewModel model;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selected = model.cartItems;
    final totalItems = model.cartCount;
    final total = model.cartTotalCents;
    final busy = model.busy;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionHeader(
          context,
          'Carrito',
          badge: selected.isEmpty ? null : '$totalItems',
        ),
        if (selected.isEmpty)
          emptyCard(
            context,
            Icons.shopping_bag_outlined,
            'Tu carrito está vacío.',
            'Pulsa el icono de carrito en un producto del catálogo.',
          ),
        for (final item in selected)
          Builder(
            builder: (context) {
              final id = item.product.id;
              final name = item.product.name;
              final quantity = item.quantity;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                  child: Row(
                    children: [
                      ProductPhoto(id: id, size: 44),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Cantidad: $quantity',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      if (selected.length > 1)
                        priceBadge(context, item.subtotalCents),
                      PopupMenuButton<String>(
                        tooltip: 'Editar cantidad de $name',
                        enabled: !busy,
                        icon: const Icon(Icons.more_vert),
                        onSelected: (action) {
                          if (action == 'add') {
                            model.add(id);
                          } else {
                            model.remove(id);
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'add',
                            enabled: quantity < 20,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.add_circle_outline_rounded,
                                  size: 18,
                                ),
                                SizedBox(width: 8),
                                Flexible(child: Text('Añadir uno')),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'remove',
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.remove_circle_outline_rounded,
                                  size: 18,
                                ),
                                SizedBox(width: 8),
                                Flexible(child: Text('Quitar uno')),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        if (selected.isNotEmpty) ...[
          const SizedBox(height: 4),
          Card(
            color: scheme.primaryContainer.withValues(alpha: 0.35),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '$totalItems ${totalItems == 1 ? 'producto' : 'productos'}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      priceBadge(context, total, large: true),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: busy ? null : model.confirm,
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: const Text('Confirmar pedido'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

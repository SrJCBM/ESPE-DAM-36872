import 'package:material_ui/material_ui.dart';

import '../core/widgets/catalog_widgets.dart';
import '../core/widgets/product_photo.dart';
import '../model/product.dart';
import '../viewmodel/cafeteria_viewmodel.dart';

class CatalogPage extends StatelessWidget {
  const CatalogPage({super.key, required this.model});

  final CafeteriaViewModel model;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      sectionHeader(
        context,
        'Menú de la cafetería',
        badge: '${model.products.length}',
      ),
      for (final item in model.products)
        _ProductCard(
          product: item,
          quantity: model.quantityFor(item.id),
          onAdd: model.busy || model.quantityFor(item.id) >= 20
              ? null
              : () => model.add(item.id),
        ),
    ],
  );
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.quantity,
    required this.onAdd,
  });

  final Product product;
  final int quantity;
  final VoidCallback? onAdd;

  Future<void> _showPhoto(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(product.name),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: ProductPhoto(
              id: product.id,
              size: 280,
              fit: BoxFit.contain,
              square: false,
              semanticLabel: 'Foto de ${product.name}',
            ),
          ),
          const SizedBox(height: 12),
          if (product.detailDescription ?? product.description
              case final description?)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(description),
            ),
          priceBadge(context, product.priceCents),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => _showPhoto(context),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 0, 12),
                child: Row(
                  children: [
                    ProductPhoto(id: product.id),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (product.description case final description?)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                description,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              priceBadge(context, product.priceCents),
                              if (quantity > 0)
                                Text(
                                  'En carrito: $quantity',
                                  style: theme.textTheme.labelMedium,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: IconButton(
              key: ValueKey('add-${product.id}'),
              tooltip: 'Agregar ${product.name} al carrito',
              onPressed: onAdd,
              icon: const Icon(Icons.add_shopping_cart_rounded),
              color: scheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

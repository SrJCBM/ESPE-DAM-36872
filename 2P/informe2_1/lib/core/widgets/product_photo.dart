import 'package:material_ui/material_ui.dart';

class ProductPhoto extends StatelessWidget {
  const ProductPhoto({
    super.key,
    required this.id,
    this.size = 56,
    this.fit = BoxFit.cover,
    this.square = true,
    this.semanticLabel,
  });

  final String id;
  final double size;
  final BoxFit fit;
  final bool square;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final path = switch (id) {
      'latte' => 'assets/products/latte.jpg',
      'moka' => 'assets/products/moka.jpg',
      'te' => 'assets/products/te.jpg',
      'croissant' => 'assets/products/croissant.jpg',
      _ => null,
    };
    final fallback = ColoredBox(
      color: scheme.primaryContainer,
      child: Icon(
        Icons.image_outlined,
        size: size / 2,
        color: scheme.onPrimaryContainer,
      ),
    );

    return SizedBox(
      width: size,
      height: square ? size : null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: path == null
            ? fallback
            : Image.asset(
                path,
                fit: fit,
                semanticLabel: semanticLabel,
                excludeFromSemantics: semanticLabel == null,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}

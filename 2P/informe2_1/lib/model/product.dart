import '../core/api.dart';

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.priceCents,
    this.description,
    this.detailDescription,
  });

  factory Product.fromJson(Json json) => Product(
    id: json['id'] as String,
    name: json['name'] as String,
    priceCents: json['price'] as int,
    description: json['description'] as String?,
    detailDescription: json['detail_description'] as String?,
  );

  final String id;
  final String name;
  final int priceCents;
  final String? description;
  final String? detailDescription;
}

class CartItem {
  const CartItem(this.product, this.quantity);

  final Product product;
  final int quantity;

  int get subtotalCents => product.priceCents * quantity;
}

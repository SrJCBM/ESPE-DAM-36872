import '../core/api.dart';

class Order {
  const Order({
    required this.id,
    required this.items,
    required this.totalCents,
    required this.status,
    required this.stage,
    this.owner,
  });

  static const stages = ['Registrado', 'En preparación', 'Listo', 'Entregado'];

  factory Order.fromJson(Json json) => Order(
    id: json['id'] as int,
    items: List.unmodifiable(
      (json['items'] as List).cast<Json>().map(OrderItem.fromJson),
    ),
    totalCents: json['total'] as int,
    status: json['status'] as String,
    stage: json['stage'] as int,
    owner: json['owner'] as String?,
  );

  final int id;
  final List<OrderItem> items;
  final int totalCents;
  final String status;
  final int stage;
  final String? owner;
}

class OrderItem {
  const OrderItem(this.name, this.quantity);

  factory OrderItem.fromJson(Json json) =>
      OrderItem(json['name'] as String, json['quantity'] as int);

  final String name;
  final int quantity;
}

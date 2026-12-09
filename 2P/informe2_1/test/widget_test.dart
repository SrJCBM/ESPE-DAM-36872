import 'package:flutter_test/flutter_test.dart';
import 'package:informe2_1/core/api.dart';
import 'package:informe2_1/view/cafeteria_app.dart';
import 'package:material_ui/material_ui.dart';

const latteDetail =
    'Un espresso mezclado con leche caliente y coronado con una capa fina de espuma.';

class DemoApi extends Api {
  Json? lastOrder;
  final orders = <Json>[];

  @override
  Future<Json> request(String method, String path, [Json? body]) async {
    return switch ((method, path)) {
      ('POST', '/login') => {
        'token': body?['username'] == 'cocina'
            ? 'staff-session'
            : 'customer-session',
        'role': body?['username'] == 'cocina' ? 'staff' : 'customer',
      },
      ('GET', '/products') => {
        'products': [
          {
            'id': 'latte',
            'name': 'Café latte',
            'description': 'Espresso con leche y espuma',
            'detail_description': latteDetail,
            'price': 250,
          },
          {
            'id': 'moka',
            'name': 'Café moka',
            'description': 'Espresso, chocolate y leche',
            'price': 300,
          },
        ],
      },
      ('GET', '/orders') => {'orders': orders},
      ('POST', '/orders') => createOrder(body!),
      ('PATCH', '/orders/1/status') => updateOrder(body!),
      ('POST', '/logout') => {'ok': true},
      _ => throw StateError('Solicitud inesperada: $method $path'),
    };
  }

  Json updateOrder(Json body) {
    const states = ['Registrado', 'En preparación', 'Listo', 'Entregado'];
    final stage = body['stage'] as int;
    orders[0] = {...orders[0], 'stage': stage, 'status': states[stage]};
    return {'order': orders[0], 'push': 'disabled'};
  }

  Json createOrder(Json body) {
    lastOrder = body;
    orders.add({
      'id': 1,
      'status': 'Registrado',
      'stage': 0,
      'total': 250,
      'items': [
        {'name': 'Café latte', 'quantity': 1},
      ],
    });
    return {'order': orders.last, 'push': 'disabled'};
  }
}

void main() {
  testWidgets('Amplía una foto y registra un pedido desde el catálogo', (
    tester,
  ) async {
    final api = DemoApi();
    await tester.pumpWidget(CafeteriaApp(api: api));
    expect(find.text('Cafetería ESPE'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).last).obscureText,
      isTrue,
    );
    await tester.enterText(find.byType(TextField).first, 'cliente');
    await tester.enterText(find.byType(TextField).last, 'Cafe2026');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Ver imagen'), findsNothing);
    expect(find.text('Espresso con leche y espuma'), findsOneWidget);
    expect(find.text(latteDetail), findsNothing);
    expect(find.byTooltip('Agregar Café latte al carrito'), findsOneWidget);
    await tester.tap(find.text('Café latte'));
    await tester.pumpAndSettle();
    final preview = find.bySemanticsLabel('Foto de Café latte');
    expect(preview, findsOneWidget);
    expect(find.text(latteDetail), findsOneWidget);
    expect(tester.getSize(preview).width, greaterThan(56));
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('add-latte')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Carrito'));
    await tester.pumpAndSettle();
    expect(find.text('Cantidad: 1'), findsOneWidget);
    expect(find.text('\$2.50'), findsOneWidget);
    expect(
      tester.widget<Image>(find.byType(Image)).image,
      isA<AssetImage>().having(
        (image) => image.assetName,
        'assetName',
        'assets/products/latte.jpg',
      ),
    );
    await tester.tap(find.text('Confirmar pedido'));
    await tester.pumpAndSettle();
    expect(api.lastOrder, {
      'items': {'latte': 1},
    });
    expect(find.text('Pedido #1 · Registrado'), findsOneWidget);
  });

  testWidgets('Edita carrito, consulta avisos y avanza pedido en cocina', (
    tester,
  ) async {
    final api = DemoApi();
    await tester.pumpWidget(CafeteriaApp(api: api));

    await tester.tap(find.byTooltip('Mostrar contraseña'));
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField).last).obscureText,
      isFalse,
    );

    await tester.enterText(find.byType(TextField).first, 'cliente');
    await tester.enterText(find.byType(TextField).last, 'Cafe2026');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('\$2.50'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('add-latte')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Carrito'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar cantidad de Café latte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Añadir uno'));
    await tester.pumpAndSettle();

    expect(find.text('Cantidad: 2'), findsOneWidget);
    expect(find.text('\$5.00'), findsOneWidget);

    await tester.tap(find.text('Confirmar pedido'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Avisos'));
    await tester.pumpAndSettle();
    expect(find.text('Avisos recibidos'), findsOneWidget);
    expect(
      find.text('Aún no hay avisos recibidos en esta sesión.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'cocina');
    await tester.enterText(find.byType(TextField).last, 'Cocina2026');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Pedidos de cocina'), findsOneWidget);
    await tester.tap(find.byTooltip('Cambiar estado del pedido 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marcar como en preparación'));
    await tester.pumpAndSettle();

    expect(find.text('Pedido #1 · En preparación'), findsOneWidget);
  });

  testWidgets('El carrito muestra subtotales si hay productos distintos', (
    tester,
  ) async {
    await tester.pumpWidget(CafeteriaApp(api: DemoApi()));
    await tester.enterText(find.byType(TextField).first, 'cliente');
    await tester.enterText(find.byType(TextField).last, 'Cafe2026');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    for (final id in ['latte', 'moka']) {
      final button = find.byKey(ValueKey('add-$id'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Carrito'));
    await tester.pumpAndSettle();

    for (final amount in ['\$2.50', '\$3.00', '\$5.50']) {
      expect(find.text(amount), findsOneWidget);
    }
  });
}

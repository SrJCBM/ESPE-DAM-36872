import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/api.dart';
import '../viewmodel/cafeteria_viewmodel.dart';
import 'cart_page.dart';
import 'catalog_page.dart';
import 'login_page.dart';
import 'notifications_page.dart';
import 'orders_page.dart';

class CafeteriaPage extends StatefulWidget {
  const CafeteriaPage({super.key, this.api});

  final Api? api;

  @override
  State<CafeteriaPage> createState() => _CafeteriaPageState();
}

class _CafeteriaPageState extends State<CafeteriaPage> {
  late final CafeteriaViewModel model;
  late final StreamSubscription<String> feedback;

  @override
  void initState() {
    super.initState();
    model = CafeteriaViewModel(widget.api ?? Api());
    feedback = model.feedback.listen((message) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    });
  }

  @override
  void dispose() {
    unawaited(feedback.cancel());
    model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: model, builder: _buildPage);

  Widget _buildPage(BuildContext context, Widget? child) {
    final scheme = Theme.of(context).colorScheme;
    final cartCount = model.cartCount;
    final role = model.role;
    final staff = model.staff;
    final busy = model.busy;
    final tab = model.tab;
    final error = model.error;
    final notices = model.notices;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                staff ? Icons.soup_kitchen_rounded : Icons.local_cafe_rounded,
                size: 20,
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                role == null
                    ? 'Cafetería ESPE'
                    : staff
                    ? 'Cocina'
                    : 'Cafetería ESPE',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        actions: [
          if (role != null)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Chip(
                visualDensity: VisualDensity.compact,
                side: BorderSide.none,
                backgroundColor: staff
                    ? scheme.secondaryContainer
                    : scheme.primaryContainer.withValues(alpha: 0.7),
                label: Text(
                  staff ? 'Personal' : 'Cliente',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: staff
                        ? scheme.onSecondaryContainer
                        : scheme.onPrimaryContainer,
                  ),
                ),
              ),
            ),
          if (role != null)
            IconButton(
              tooltip: 'Cerrar sesión',
              onPressed: busy ? null : model.logout,
              icon: const Icon(Icons.logout_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                if (busy) const LinearProgressIndicator(minHeight: 3),
                if (error case final message?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Material(
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: 20,
                              color: scheme.onErrorContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                message,
                                style: TextStyle(
                                  color: scheme.onErrorContainer,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: role == null
                      ? LoginPage(busy: busy, onLogin: model.login)
                      : staff
                      ? OrdersPage(model: model)
                      : switch (tab) {
                          0 => CatalogPage(model: model),
                          1 => CartPage(model: model),
                          2 => OrdersPage(model: model),
                          _ => NotificationsPage(model: model),
                        },
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: role == 'customer'
          ? NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: busy ? null : model.selectTab,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.local_cafe_outlined),
                  selectedIcon: Icon(Icons.local_cafe_rounded),
                  label: 'Catálogo',
                ),
                NavigationDestination(
                  icon: Badge.count(
                    count: cartCount,
                    isLabelVisible: cartCount > 0,
                    child: const Icon(Icons.shopping_bag_outlined),
                  ),
                  selectedIcon: Badge.count(
                    count: cartCount,
                    isLabelVisible: cartCount > 0,
                    child: const Icon(Icons.shopping_bag_rounded),
                  ),
                  label: 'Carrito',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long_rounded),
                  label: 'Pedidos',
                ),
                NavigationDestination(
                  icon: Badge.count(
                    count: notices.length,
                    isLabelVisible: notices.isNotEmpty,
                    child: const Icon(Icons.notifications_outlined),
                  ),
                  selectedIcon: Badge.count(
                    count: notices.length,
                    isLabelVisible: notices.isNotEmpty,
                    child: const Icon(Icons.notifications_rounded),
                  ),
                  label: 'Avisos',
                ),
              ],
            )
          : null,
    );
  }
}

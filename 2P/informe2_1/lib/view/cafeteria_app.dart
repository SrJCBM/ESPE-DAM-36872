import 'package:material_ui/material_ui.dart';

import '../core/api.dart';
import '../core/theme/app_theme.dart';
import 'cafeteria_page.dart';

class CafeteriaApp extends StatelessWidget {
  const CafeteriaApp({super.key, this.api});

  final Api? api;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Cafetería ESPE',
    debugShowCheckedModeBanner: false,
    theme: cafeteriaTheme(),
    home: CafeteriaPage(api: api),
  );
}

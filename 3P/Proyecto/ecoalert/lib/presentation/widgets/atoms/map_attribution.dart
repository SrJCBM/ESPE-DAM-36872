import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// Crédito que exige la licencia de OpenStreetMap.
class MapAttribution extends StatelessWidget {
  const MapAttribution({super.key});

  @override
  Widget build(BuildContext context) => SimpleAttributionLayer(
    alignment: Alignment.bottomLeft,
    backgroundColor: const Color(0xCCFFFFFF),
    foregroundColor: AppColors.inkSoft,
    builder: (_) => const Text(
      '© colaboradores de OpenStreetMap',
      style: TextStyle(fontSize: 10, color: AppColors.inkSoft),
    ),
  );
}

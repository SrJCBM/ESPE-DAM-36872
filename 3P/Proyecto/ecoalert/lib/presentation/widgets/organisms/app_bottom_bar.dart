import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// Barra inferior con la cámara al centro, como en el mockup.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    required this.currentIndex,
    required this.onSelected,
    required this.onCapture,
    super.key,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.surface,
      border: Border(top: BorderSide(color: AppColors.line)),
    ),
    child: SafeArea(
      top: false,
      // La barra conserva su altura; las etiquetas crecen hasta un 20 %.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              _item(0, LucideIcons.map, 'Mapa'),
              _item(1, LucideIcons.clipboardList, 'Reportes'),
              Expanded(
                child: Center(
                  child: Semantics(
                    button: true,
                    label: 'Reportar un lugar con basura',
                    child: Material(
                      color: AppColors.green,
                      shape: const CircleBorder(),
                      elevation: 3,
                      shadowColor: AppColors.green.withValues(alpha: 0.5),
                      child: InkWell(
                        key: const Key('capturar'),
                        customBorder: const CircleBorder(),
                        onTap: onCapture,
                        child: const SizedBox.square(
                          dimension: 50,
                          child: Icon(
                            LucideIcons.camera,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _item(2, LucideIcons.chartColumn, 'Sectores'),
              _item(3, LucideIcons.user, 'Perfil'),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _item(int index, IconData icon, String label) => Expanded(
    child: _BarItem(
      icon: icon,
      label: label,
      isSelected: currentIndex == index,
      onTap: () => onSelected(index),
    ),
  );
}

class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.greenDark : AppColors.muted;
    return Semantics(
      button: true,
      selected: isSelected,
      child: InkResponse(
        onTap: onTap,
        radius: 40,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

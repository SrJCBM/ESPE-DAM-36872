import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/waste_category.dart';
import '../../viewmodels/capture_view_model.dart';
import '../atoms/tags.dart';
import '../molecules/notices.dart';

/// Resultado de la detección, con las categorías que se pueden ajustar.
class CaptureSheet extends StatelessWidget {
  const CaptureSheet({
    required this.onRetake,
    required this.onContinue,
    super.key,
  });

  final VoidCallback onRetake;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<CaptureViewModel>();
    final text = Theme.of(context).textTheme;
    final count = model.result.detections.length;
    final confidence = model.result.averageConfidence;
    final isUnsure = confidence < 0.6;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    model.isAnalyzing
                        ? 'Analizando la foto…'
                        : count == 0
                        ? 'No se reconocieron residuos'
                        : Formatters.count(
                            count,
                            'residuo detectado',
                            'residuos detectados',
                          ),
                    style: text.titleLarge,
                  ),
                ),
                if (count > 0)
                  SoftTag(
                    label: '${Formatters.percent(confidence)} de confianza',
                    color: isUnsure ? AppColors.amberDark : AppColors.greenDark,
                    background: isUnsure
                        ? AppColors.amberSoft
                        : AppColors.greenSoft,
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(switch (model) {
              CaptureViewModel(isAnalyzing: false) when count == 0 =>
                'Elige tú los tipos de residuo, o acércate y repite la foto.',
              CaptureViewModel(shouldMoveCloser: true) =>
                'Se ve lejos: corrige las categorías, o acércate y repite.',
              _ => 'Toca una categoría para corregir la clasificación.',
            }, style: text.bodySmall),
            const SizedBox(height: 14),
            if (model.isAnalyzing)
              const LinearProgressIndicator()
            else
              Wrap(
                spacing: 8,
                children: [
                  for (final category in WasteCategory.values)
                    FilterChip(
                      label: Text(category.label),
                      selected: model.categories.contains(category),
                      onSelected: (_) => model.toggle(category),
                      labelStyle: text.labelMedium?.copyWith(
                        color: model.categories.contains(category)
                            ? AppColors.greenDark
                            : AppColors.inkSoft,
                      ),
                      checkmarkColor: AppColors.greenDark,
                      backgroundColor: AppColors.fill,
                      selectedColor: AppColors.greenSoft,
                      side: BorderSide(
                        color: model.categories.contains(category)
                            ? AppColors.green
                            : Colors.transparent,
                      ),
                      shape: const StadiumBorder(),
                    ),
                ],
              ),
            if (model.error != null) ...[
              const SizedBox(height: 10),
              InlineNotice(message: model.error!),
            ] else if (model.location != null && model.canContinue) ...[
              const SizedBox(height: 10),
              const InlineNotice(
                kind: NoticeKind.success,
                message: 'Ubicación y foto listas para el reporte',
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                IconButton.outlined(
                  tooltip: 'Tomar otra foto',
                  onPressed: onRetake,
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(52),
                    side: const BorderSide(color: AppColors.line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(LucideIcons.rotateCcw, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    key: const Key('continuar'),
                    onPressed: model.canContinue ? onContinue : null,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(child: Text('Continuar al reporte')),
                        SizedBox(width: 10),
                        Icon(LucideIcons.arrowRight, size: 19),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:io';

import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/entities/accumulation_level.dart';
import '../../domain/entities/report_status.dart';
import '../../domain/usecases/submit_report.dart';
import '../navigation/routes.dart';
import '../viewmodels/confirm_report_view_model.dart';
import '../viewmodels/reports_view_model.dart';
import '../widgets/atoms/busy_button.dart';
import '../widgets/atoms/tags.dart';
import '../widgets/molecules/notices.dart';
import '../widgets/molecules/report_card.dart';
import 'pick_location_view.dart';

/// Último paso: revisar el lugar, elegir el nivel y enviar.
class ConfirmReportView extends StatefulWidget {
  const ConfirmReportView({super.key});

  @override
  State<ConfirmReportView> createState() => _ConfirmReportViewState();
}

class _ConfirmReportViewState extends State<ConfirmReportView> {
  SubmitResult? _result;

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    final result = await context.read<ConfirmReportViewModel>().send();
    if (result != null && mounted) setState(() => _result = result);
  }

  Future<void> _pickLocation() async {
    final model = context.read<ConfirmReportViewModel>();
    final reports = context.read<ReportsViewModel>();
    final location = await PickLocationView.show(
      context,
      model.place?.location ??
          reports.location ??
          reports.reports.firstOrNull?.location,
    );
    if (location != null && mounted) await model.pickLocation(location);
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return PopScope(
      canPop: result == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.map);
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: result == null ? _form(context) : _Sent(result),
      ),
    );
  }

  Widget _form(BuildContext context) {
    final model = context.watch<ConfirmReportViewModel>();
    final reports = context.watch<ReportsViewModel>();
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Confirmar reporte'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: SoftTag(label: 'Paso 3 de 3'),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          28 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PlaceRow(model),
                  if (model.error != null) ...[
                    const SizedBox(height: 12),
                    InlineNotice(
                      message: model.error!,
                      actionLabel: model.needsSettings ? 'Ajustes' : null,
                      onAction: model.needsSettings
                          ? model.openSettings
                          : model.place == null
                          ? model.locate
                          : null,
                    ),
                  ],
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      key: const Key('elegir-punto'),
                      onPressed: model.isSending ? null : _pickLocation,
                      icon: const Icon(LucideIcons.map, size: 18),
                      label: Text(
                        model.place == null
                            ? 'Elegir en el mapa'
                            : 'Cambiar en el mapa',
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Nivel de acumulación', style: text.labelLarge),
                  const SizedBox(height: 8),
                  _LevelSelector(
                    selected: model.level,
                    onSelected: model.setLevel,
                  ),
                  const SizedBox(height: 18),
                  Text('Residuos', style: text.labelLarge),
                  const SizedBox(height: 8),
                  CategoryTags(model.draft.categories),
                  const SizedBox(height: 18),
                  Text('Descripción (opcional)', style: text.labelLarge),
                  const SizedBox(height: 8),
                  TextField(
                    key: const Key('descripcion'),
                    onChanged: model.setDescription,
                    minLines: 2,
                    maxLines: 4,
                    maxLength: SubmitReport.maxDescription,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'Botellas y cajas junto al contenedor…',
                      fillColor: AppColors.background,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          BusyButton(
            key: const Key('enviar'),
            label: model.isSending ? 'Enviando…' : 'Enviar reporte ambiental',
            icon: LucideIcons.send,
            isBusy: model.isSending,
            onPressed: model.canSend ? _send : null,
          ),
          if (reports.mine.isNotEmpty) ...[
            const SizedBox(height: 26),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Seguimiento de mis reportes',
                    style: text.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => context.go(Routes.reports),
                  child: const Text('Ver todos'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const _StatusFlow(),
            for (final report in reports.mine.take(2)) ...[
              const SizedBox(height: 10),
              ReportCard(
                report: report,
                onTap: () => context.push(Routes.report(report.id)),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow(this.model);

  final ConfirmReportViewModel model;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final place = model.place;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(model.draft.photoPath),
                width: 84,
                height: 84,
                cacheWidth: 300,
                fit: BoxFit.cover,
                semanticLabel: 'Foto del reporte',
              ),
            ),
            if (model.draft.detectionCount > 0)
              Positioned(
                left: 5,
                bottom: 5,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.greenDark,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${model.draft.detectionCount} IA',
                    style: text.labelSmall?.copyWith(color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: place == null
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    model.isLocating
                        ? 'Buscando la dirección…'
                        : 'Falta la ubicación',
                    style: text.titleSmall,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name,
                      style: text.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(place.sector, style: text.bodySmall),
                    Text(place.location.formatted, style: text.bodySmall),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          LucideIcons.mapPin,
                          size: 14,
                          color: AppColors.greenDark,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            model.isPicked
                                ? 'Elegida en el mapa'
                                : 'Ubicación automática',
                            style: text.labelSmall?.copyWith(
                              color: AppColors.greenDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _LevelSelector extends StatelessWidget {
  const _LevelSelector({required this.selected, required this.onSelected});

  final AccumulationLevel selected;
  final ValueChanged<AccumulationLevel> onSelected;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final level in AccumulationLevel.values) ...[
        if (level.index > 0) const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            button: true,
            selected: level == selected,
            child: InkWell(
              key: Key('nivel-${level.name}'),
              onTap: () => onSelected(level),
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: level == selected ? level.tone.soft : AppColors.fill,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    width: 1.5,
                    color: level == selected
                        ? level.tone.main
                        : Colors.transparent,
                  ),
                ),
                child: Text(
                  level.label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: level == selected
                        ? level.tone.text
                        : AppColors.inkSoft,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ],
  );
}

class _StatusFlow extends StatelessWidget {
  const _StatusFlow();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    decoration: BoxDecoration(
      color: AppColors.fill,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final status in ReportStatus.values) ...[
          if (status.index > 0)
            const Icon(
              LucideIcons.arrowRight,
              size: 14,
              color: AppColors.muted,
            ),
          Text(
            status.label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: status.tone.text),
          ),
        ],
      ],
    ),
  );
}

class _Sent extends StatelessWidget {
  const _Sent(this.result);

  final SubmitResult result;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  color: result.delivered
                      ? AppColors.greenSoft
                      : AppColors.amberSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  result.delivered
                      ? LucideIcons.check
                      : LucideIcons.cloudUpload,
                  size: 42,
                  color: result.delivered
                      ? AppColors.greenDark
                      : AppColors.amberDark,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                result.delivered ? 'Reporte enviado' : 'Reporte guardado',
                style: text.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                result.delivered
                    ? 'Recibirás un aviso cuando ${result.report.placeName} sea atendido.'
                    : 'Se enviará solo cuando el teléfono recupere la conexión.',
                style: text.bodyLarge?.copyWith(color: AppColors.muted),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('seguimiento'),
                  onPressed: () => context.go(Routes.reports),
                  child: const Text('Ver seguimiento'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: const Key('volver-mapa'),
                  onPressed: () => context.go(Routes.map),
                  child: const Text('Volver al mapa'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

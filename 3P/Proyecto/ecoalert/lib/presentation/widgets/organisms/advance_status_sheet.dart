import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../domain/entities/failure.dart';
import '../../../domain/entities/report.dart';
import '../../viewmodels/reports_view_model.dart';
import '../atoms/busy_button.dart';
import '../molecules/notices.dart';

/// Hoja con la que un administrador avanza el estado de un reporte.
class AdvanceStatusSheet extends StatefulWidget {
  const AdvanceStatusSheet({required this.report, super.key});

  final Report report;

  static Future<bool?> show(BuildContext context, Report report) =>
      showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => AdvanceStatusSheet(report: report),
      );

  @override
  State<AdvanceStatusSheet> createState() => _AdvanceStatusSheetState();
}

class _AdvanceStatusSheetState extends State<AdvanceStatusSheet> {
  final _note = TextEditingController();
  bool _isBusy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      await context.read<ReportsViewModel>().advance(
        widget.report,
        note: _note.text,
      );
      if (mounted) Navigator.pop(context, true);
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _error = failure.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final next = widget.report.status.next!;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 +
            MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pasar a «${next.label}»', style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            'La persona que reportó ${widget.report.placeName} recibirá un aviso.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _note,
            maxLines: 3,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Nota opcional: cuadrilla asignada, trabajo realizado…',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            InlineNotice(message: _error!),
          ],
          const SizedBox(height: 12),
          BusyButton(
            label: 'Confirmar cambio',
            isBusy: _isBusy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

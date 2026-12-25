import 'dart:typed_data';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/report.dart';
import '../../viewmodels/reports_view_model.dart';

/// Foto de un reporte, tomada del dispositivo o de Firestore.
class ReportPhoto extends StatefulWidget {
  const ReportPhoto({
    required this.report,
    this.width,
    this.height,
    this.radius = 12,
    super.key,
  });

  final Report report;
  final double? width;
  final double? height;
  final double radius;

  @override
  State<ReportPhoto> createState() => _ReportPhotoState();
}

class _ReportPhotoState extends State<ReportPhoto> {
  late Future<Uint8List?> _photo = _load();

  Future<Uint8List?> _load() =>
      context.read<ReportsViewModel>().loadPhoto(widget.report);

  @override
  void didUpdateWidget(ReportPhoto old) {
    super.didUpdateWidget(old);
    if (old.report.id != widget.report.id) _photo = _load();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(widget.radius),
    child: SizedBox(
      width: widget.width,
      height: widget.height,
      child: ColoredBox(
        color: AppColors.fill,
        child: FutureBuilder(
          future: _photo,
          builder: (context, snapshot) {
            final bytes = snapshot.data;
            if (bytes != null) {
              return Image.memory(
                bytes,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                semanticLabel: 'Foto de ${widget.report.placeName}',
              );
            }
            return Center(
              child: Icon(
                snapshot.connectionState == ConnectionState.done
                    ? LucideIcons.imageOff
                    : LucideIcons.image,
                color: AppColors.muted,
                size: 22,
              ),
            );
          },
        ),
      ),
    ),
  );
}

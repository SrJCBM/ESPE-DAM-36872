import 'package:material_ui/material_ui.dart';

import '../../domain/entities/accumulation_level.dart';
import '../../domain/entities/report_status.dart';
import '../../domain/entities/waste_category.dart';

/// Paleta tomada de los mockups de EcoAlert.
abstract final class AppColors {
  static const green = Color(0xFF16A34A);
  static const greenDark = Color(0xFF15803D);
  static const greenSoft = Color(0xFFDCFCE7);
  static const greenFaint = Color(0xFFF0FDF4);

  static const ink = Color(0xFF0F172A);
  static const inkSoft = Color(0xFF475569);
  static const muted = Color(0xFF64748B);
  static const line = Color(0xFFE2E8F0);
  static const fill = Color(0xFFF1F5F9);
  static const background = Color(0xFFF8FAFC);
  static const surface = Colors.white;

  static const amber = Color(0xFFD97706);
  static const amberDark = Color(0xFF92400E);
  static const amberSoft = Color(0xFFFEF3C7);
  static const blue = Color(0xFF2563EB);
  static const blueDark = Color(0xFF1E40AF);
  static const blueSoft = Color(0xFFDBEAFE);
  static const teal = Color(0xFF059669);
  static const tealDark = Color(0xFF065F46);
  static const tealSoft = Color(0xFFD1FAE5);
  static const red = Color(0xFFDC2626);
  static const redDark = Color(0xFF991B1B);
  static const redSoft = Color(0xFFFEE2E2);
}

/// Tono principal, texto y fondo de un elemento con significado.
typedef Tone = ({Color main, Color text, Color soft});

extension StatusTone on ReportStatus {
  Tone get tone => switch (this) {
    ReportStatus.pendiente => (
      main: AppColors.amber,
      text: AppColors.amberDark,
      soft: AppColors.amberSoft,
    ),
    ReportStatus.enAtencion => (
      main: AppColors.blue,
      text: AppColors.blueDark,
      soft: AppColors.blueSoft,
    ),
    ReportStatus.resuelto => (
      main: AppColors.teal,
      text: AppColors.tealDark,
      soft: AppColors.tealSoft,
    ),
  };
}

extension LevelTone on AccumulationLevel {
  Tone get tone => switch (this) {
    AccumulationLevel.bajo => (
      main: AppColors.teal,
      text: AppColors.tealDark,
      soft: AppColors.tealSoft,
    ),
    AccumulationLevel.medio => (
      main: AppColors.amber,
      text: AppColors.amberDark,
      soft: AppColors.amberSoft,
    ),
    AccumulationLevel.critico => (
      main: AppColors.red,
      text: AppColors.redDark,
      soft: AppColors.redSoft,
    ),
  };
}

extension CategoryColor on WasteCategory {
  /// Color de las cajas de detección y de las barras por tipo.
  Color get color => switch (this) {
    WasteCategory.plastico => const Color(0xFF22C55E),
    WasteCategory.papel => const Color(0xFFF59E0B),
    WasteCategory.vidrio => const Color(0xFF06B6D4),
    WasteCategory.organico => const Color(0xFFA16207),
    WasteCategory.otros => const Color(0xFF94A3B8),
  };
}

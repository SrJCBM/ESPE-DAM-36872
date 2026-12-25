import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../viewmodels/auth_view_model.dart';
import '../widgets/atoms/app_logo.dart';

/// Presenta el flujo del reporte la primera vez que se abre la app.
class OnboardingView extends StatelessWidget {
  const OnboardingView({super.key});

  static const _steps = [
    (LucideIcons.camera, 'Captura el lugar', 'Toma una foto de la basura.'),
    (
      LucideIcons.scan,
      'Identifica los residuos',
      'El modelo los reconoce en tu teléfono y tú los corriges.',
    ),
    (LucideIcons.mapPin, 'Ubica el punto', 'El GPS añade el sector.'),
    (
      LucideIcons.send,
      'Envía y da seguimiento',
      'Recibe un aviso cuando se atienda.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppLogo(size: 40),
                    const SizedBox(height: 36),
                    Text(
                      'Reporta la basura de tu sector en cuatro pasos',
                      style: text.headlineMedium,
                    ),
                    const SizedBox(height: 28),
                    for (final (index, (icon, title, detail)) in _steps.indexed)
                      _Step(
                        icon: icon,
                        title: title,
                        detail: detail,
                        isLast: index == _steps.length - 1,
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('empezar'),
                  onPressed: context.read<AuthViewModel>().completeOnboarding,
                  child: const Text('Empezar'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.icon,
    required this.title,
    required this.detail,
    required this.isLast,
  });

  final IconData icon;
  final String title;
  final String detail;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.greenSoft,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, color: AppColors.greenDark, size: 22),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 2, color: AppColors.greenSoft),
                ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3, bottom: 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleMedium),
                  Text(
                    detail,
                    style: text.bodyMedium?.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

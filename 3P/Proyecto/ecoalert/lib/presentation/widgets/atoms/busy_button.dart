import 'package:material_ui/material_ui.dart';

/// Botón principal que muestra el progreso de su acción.
class BusyButton extends StatelessWidget {
  const BusyButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.isBusy = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool isBusy;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: isBusy ? null : onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isBusy)
            const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            )
          else if (icon != null)
            Icon(icon, size: 19),
          if (isBusy || icon != null) const SizedBox(width: 10),
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          if (trailingIcon != null && !isBusy) ...[
            const SizedBox(width: 10),
            Icon(trailingIcon, size: 19),
          ],
        ],
      ),
    ),
  );
}

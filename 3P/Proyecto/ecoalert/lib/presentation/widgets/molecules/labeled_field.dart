import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// Campo de formulario con etiqueta visible y validación.
class LabeledField extends StatefulWidget {
  const LabeledField({
    required this.label,
    required this.controller,
    required this.icon,
    required this.validator,
    this.hint,
    this.isPassword = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.capitalization = TextCapitalization.none,
    this.onSubmitted,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final IconData icon;
  final FormFieldValidator<String> validator;
  final String? hint;
  final bool isPassword;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final TextCapitalization capitalization;
  final VoidCallback? onSubmitted;

  @override
  State<LabeledField> createState() => _LabeledFieldState();
}

class _LabeledFieldState extends State<LabeledField> {
  late bool _isHidden = widget.isPassword;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(
        child: Text(
          widget.label,
          style: Theme.of(context).textTheme.labelLarge,
        ),
      ),
      const SizedBox(height: 7),
      Semantics(
        label: widget.label,
        child: TextFormField(
          controller: widget.controller,
          validator: widget.validator,
          obscureText: _isHidden,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          textCapitalization: widget.capitalization,
          autocorrect: !widget.isPassword && widget.keyboardType == null,
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          onFieldSubmitted: (_) => widget.onSubmitted?.call(),
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixIcon: Icon(widget.icon, size: 19, color: AppColors.muted),
            suffixIcon: widget.isPassword
                ? IconButton(
                    tooltip: _isHidden
                        ? 'Mostrar contraseña'
                        : 'Ocultar contraseña',
                    onPressed: () => setState(() => _isHidden = !_isHidden),
                    icon: Icon(
                      _isHidden ? LucideIcons.eye : LucideIcons.eyeOff,
                      size: 19,
                      color: AppColors.muted,
                    ),
                  )
                : null,
          ),
        ),
      ),
    ],
  );
}

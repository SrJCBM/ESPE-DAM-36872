import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/usecases/auth_usecases.dart';
import '../viewmodels/auth_view_model.dart';
import '../widgets/atoms/busy_button.dart';
import '../widgets/molecules/labeled_field.dart';
import '../widgets/molecules/notices.dart';
import '../widgets/templates/auth_template.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _repeat = TextEditingController();

  @override
  void dispose() {
    for (final controller in [_name, _email, _password, _repeat]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await context.read<AuthViewModel>().signUp(
      _name.text,
      _email.text,
      _password.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    return AuthTemplate(
      title: 'Crea tu cuenta',
      subtitle: 'Con ella guardas y sigues tus reportes.',
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LabeledField(
                key: const Key('nombre'),
                label: 'Nombre y apellido',
                icon: LucideIcons.user,
                controller: _name,
                validator: CredentialRules.name,
                capitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
              ),
              const SizedBox(height: 16),
              LabeledField(
                key: const Key('correo'),
                label: 'Correo electrónico',
                hint: 'nombre@correo.com',
                icon: LucideIcons.mail,
                controller: _email,
                validator: CredentialRules.email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: 16),
              LabeledField(
                key: const Key('contrasena'),
                label: 'Contraseña',
                hint: '8 caracteres, con letras y números',
                icon: LucideIcons.lock,
                controller: _password,
                validator: CredentialRules.password,
                isPassword: true,
                autofillHints: const [AutofillHints.newPassword],
              ),
              const SizedBox(height: 16),
              LabeledField(
                key: const Key('repetir'),
                label: 'Repite la contraseña',
                icon: LucideIcons.lock,
                controller: _repeat,
                validator: (value) => value == _password.text
                    ? null
                    : 'Las contraseñas no coinciden',
                isPassword: true,
                textInputAction: TextInputAction.done,
                onSubmitted: _submit,
              ),
              const SizedBox(height: 20),
              if (auth.error != null) ...[
                InlineNotice(message: auth.error!),
                const SizedBox(height: 14),
              ],
              BusyButton(
                key: const Key('registrar'),
                label: 'Crear cuenta',
                isBusy: auth.isBusy,
                onPressed: _submit,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: auth.isBusy
                    ? null
                    : () {
                        auth.clearError();
                        context.pop();
                      },
                child: const Text('Ya tengo una cuenta'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

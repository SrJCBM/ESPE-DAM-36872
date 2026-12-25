import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/usecases/auth_usecases.dart';
import '../navigation/routes.dart';
import '../viewmodels/auth_view_model.dart';
import '../widgets/atoms/busy_button.dart';
import '../widgets/molecules/labeled_field.dart';
import '../widgets/molecules/notices.dart';
import '../widgets/templates/auth_template.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(
    text: context.read<AuthViewModel>().lastEmail,
  );
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await context.read<AuthViewModel>().signIn(_email.text, _password.text);
  }

  Future<void> _recover() async {
    final auth = context.read<AuthViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    if (await auth.resetPassword(_email.text)) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Si el correo tiene cuenta, recibirá un enlace.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    return AuthTemplate(
      title: 'Hola de nuevo',
      subtitle: 'Ingresa para reportar y dar seguimiento.',
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                hint: 'Tu contraseña',
                icon: LucideIcons.lock,
                controller: _password,
                validator: (value) =>
                    (value ?? '').isEmpty ? 'Escribe tu contraseña' : null,
                isPassword: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onSubmitted: _submit,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: auth.isBusy ? null : _recover,
                  child: const Text('Olvidé mi contraseña'),
                ),
              ),
              const SizedBox(height: 10),
              if (auth.error != null) ...[
                InlineNotice(message: auth.error!),
                const SizedBox(height: 14),
              ],
              BusyButton(
                key: const Key('ingresar'),
                label: 'Iniciar sesión',
                isBusy: auth.isBusy,
                onPressed: _submit,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: auth.isBusy
                    ? null
                    : () {
                        auth.clearError();
                        context.push(Routes.register);
                      },
                child: const Text('Crear una cuenta'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

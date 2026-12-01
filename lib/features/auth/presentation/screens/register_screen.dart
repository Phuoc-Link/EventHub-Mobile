import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/toast_helper.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_form_feedback.dart';
import '../widgets/auth_form_layout.dart';
import '../widgets/auth_password_field.dart';
import '../widgets/auth_validators.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen>
    with AuthFormFeedback<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  Set<String> get formFields => const {
    'full_name',
    'email',
    'password',
    'password_confirmation',
  };

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final message = formError;

    return AuthFormLayout(
      title: AppStrings.createAccountTitle,
      form: AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _fullName,
                enabled: !submitting,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                validator: AuthValidators.fullName,
                forceErrorText: serverError('full_name'),
                onChanged: (_) => onFieldChanged('full_name'),
                decoration: const InputDecoration(
                  labelText: AppStrings.fullName,
                ),
              ),
              const SizedBox(height: 16),
              AuthEmailField(
                controller: _email,
                enabled: !submitting,
                serverError: serverError('email'),
                onChanged: (_) => onFieldChanged('email'),
              ),
              const SizedBox(height: 16),
              AuthPasswordField(
                controller: _password,
                label: AppStrings.password,
                validator: (input) =>
                    AuthValidators.password(input, newAccount: true),
                onChanged: (_) {
                  onFieldChanged('password');
                  onFieldChanged('password_confirmation');
                },
                enabled: !submitting,
                autofillHint: AutofillHints.newPassword,
                inputAction: TextInputAction.next,
                serverError: serverError('password'),
              ),
              const SizedBox(height: 16),
              AuthPasswordField(
                controller: _confirmation,
                label: AppStrings.passwordConfirmation,
                validator: (input) =>
                    AuthValidators.confirmation(input, _password.text),
                onChanged: (_) => onFieldChanged('password_confirmation'),
                enabled: !submitting,
                autofillHint: AutofillHints.newPassword,
                inputAction: TextInputAction.done,
                serverError: serverError('password_confirmation'),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              if (message != null) AuthFormNotice(message),
              AuthSubmitButton(
                label: AppStrings.signUp,
                busyLabel: AppStrings.signingUp,
                submitting: submitting,
                onPressed: submissionBlocked ? null : _submit,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: submitting ? null : () => context.go('/login'),
                child: const Text(
                  AppStrings.signInLink,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (submissionBlocked || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = ref.read(authProvider.notifier);
    await submitRequest(() async {
      final user = await auth.register(
        fullName: _fullName.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
        passwordConfirmation: _confirmation.text,
      );
      if (!mounted) return;
      TextInput.finishAutofillContext();
      ToastHelper.show(
        context,
        AppStrings.accountCreated,
        type: ToastType.success,
      );
      final login = Uri(path: '/login', queryParameters: {'email': user.email});
      context.go(login.toString());
    });
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_strings.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_form_feedback.dart';
import '../widgets/auth_form_layout.dart';
import '../widgets/auth_password_field.dart';
import '../widgets/auth_validators.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with AuthFormFeedback<LoginScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _email;
  final _password = TextEditingController();
  bool _showSessionMessage = true;

  @override
  Set<String> get formFields => const {'email', 'password'};

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail);
  }

  @override
  void didUpdateWidget(covariant LoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialEmail != widget.initialEmail &&
        widget.initialEmail != null) {
      _email.text = widget.initialEmail!;
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Giữ thông báo hết phiên khi router vừa chuyển từ Splash sang Đăng nhập.
    final sessionMessage = ref.watch(
      authProvider.select((state) => state.message),
    );
    final message = formError ?? (_showSessionMessage ? sessionMessage : null);

    return AuthFormLayout(
      title: AppStrings.signInTitle,
      form: AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthEmailField(
                controller: _email,
                enabled: !submitting,
                serverError: serverError('email'),
                onChanged: (_) => _edit('email'),
              ),
              const SizedBox(height: 16),
              AuthPasswordField(
                controller: _password,
                label: AppStrings.password,
                validator: AuthValidators.password,
                onChanged: (_) => _edit('password'),
                enabled: !submitting,
                autofillHint: AutofillHints.password,
                inputAction: TextInputAction.done,
                serverError: serverError('password'),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              if (message != null)
                AuthFormNotice(message, isError: formError != null),
              AuthSubmitButton(
                label: AppStrings.signIn,
                busyLabel: AppStrings.signingIn,
                submitting: submitting,
                onPressed: submissionBlocked ? null : _submit,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: submitting ? null : () => context.go('/register'),
                child: const Text(
                  AppStrings.signUpLink,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _edit(String field) {
    onFieldChanged(field);
    if (_showSessionMessage) {
      setState(() => _showSessionMessage = false);
    }
  }

  Future<void> _submit() async {
    if (submissionBlocked || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = ref.read(authProvider.notifier);
    await submitRequest(() async {
      await auth.login(email: _email.text.trim(), password: _password.text);
      if (mounted) TextInput.finishAutofillContext();
    });
  }
}

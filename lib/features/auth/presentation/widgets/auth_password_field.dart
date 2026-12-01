import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';

class AuthPasswordField extends StatefulWidget {
  const AuthPasswordField({
    super.key,
    required this.controller,
    required this.label,
    required this.validator,
    required this.onChanged,
    required this.enabled,
    required this.autofillHint,
    required this.inputAction,
    this.serverError,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String> validator;
  final ValueChanged<String> onChanged;
  final bool enabled;
  final String autofillHint;
  final TextInputAction inputAction;
  final String? serverError;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscured,
      autocorrect: false,
      enableSuggestions: false,
      enabled: widget.enabled,
      autofillHints: [widget.autofillHint],
      textInputAction: widget.inputAction,
      validator: widget.validator,
      forceErrorText: widget.serverError,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: widget.label,
        suffixIcon: IconButton(
          tooltip: _obscured
              ? AppStrings.showPassword
              : AppStrings.hidePassword,
          onPressed: widget.enabled
              ? () => setState(() => _obscured = !_obscured)
              : null,
          icon: Icon(
            _obscured
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
        ),
      ),
    );
  }
}

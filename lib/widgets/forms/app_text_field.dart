import 'package:material_ui/material_ui.dart';
import '../../core/errors/app_failure.dart';
import '../common/app_error_display.dart';
import 'password_reveal.dart';

/// Text field with inline error.
class AppTextField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String label;
  final bool obscureText;
  final TextInputType keyboardType;
  final AppFailure? error;
  final void Function(String)? onChanged;
  final String? Function(String?)? validator;

  const AppTextField({
    super.key,
    required this.controller,
    this.focusNode,
    required this.label,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.error,
    this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PasswordReveal(enabled: obscureText, builder: (obscure, eye) => TextFormField(
          controller: controller,
          focusNode: focusNode,
          obscureText: obscure,
          keyboardType: keyboardType,
          onChanged: onChanged,
          validator: validator,
          decoration: InputDecoration(labelText: label, suffixIcon: eye),
        )),
        if (error != null) AppInlineError(failure: error!),
      ],
    );
  }
}

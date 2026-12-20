import 'package:material_ui/material_ui.dart';

import '../../widgets/forms/app_text_field.dart';

/// Names the replacement Principal. Pops with (name, email).
class ReplacementDialog extends StatefulWidget {
  const ReplacementDialog({super.key});

  @override
  State<ReplacementDialog> createState() => _ReplacementDialogState();
}

class _ReplacementDialogState extends State<ReplacementDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Replacement Principal'),
        scrollable: true,
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Use an email that has no account in this app.'),
              AppTextField(
                controller: _name,
                label: 'Full name',
                validator: (v) {
                  final length = (v ?? '').trim().length;
                  return length < 2 || length > 100
                      ? 'Enter the full name'
                      : null;
                },
              ),
              AppTextField(
                controller: _email,
                label: 'Email',
                keyboardType: TextInputType.emailAddress,
                validator: (v) => (v == null || !v.contains('@'))
                    ? 'Enter a valid email'
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              Navigator.pop(
                context,
                (_name.text.trim(), _email.text.trim().toLowerCase()),
              );
            },
            child: const Text('Next'),
          ),
        ],
      );
}

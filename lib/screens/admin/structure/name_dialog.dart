import 'package:material_ui/material_ui.dart';
import '../../../widgets/forms/app_text_field.dart';

/// Returns the new name, or nothing if cancelled.
class NameDialog extends StatefulWidget {
  final String name;
  const NameDialog(this.name, {super.key});

  @override
  State<NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<NameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Edit subject'),
        content: Form(
          key: _formKey,
          child: AppTextField(
            controller: _controller,
            label: 'Course code and name',
            validator: (v) {
              final length = (v ?? '').trim().length;
              return length < 2 || length > 100 ? 'Enter the name' : null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (_formKey.currentState!.validate()) {
                Navigator.of(context).pop(_controller.text.trim());
              }
            },
            child: const Text('Save'),
          ),
        ],
      );
}

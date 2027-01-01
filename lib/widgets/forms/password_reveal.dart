import 'package:material_ui/material_ui.dart';

/// Gives a password field its show / hide eye. Starts hidden.
class PasswordReveal extends StatefulWidget {
  /// False for ordinary fields: nothing is hidden and there is no eye.
  final bool enabled;
  final Widget Function(bool obscure, Widget? eye) builder;

  const PasswordReveal({super.key, this.enabled = true, required this.builder});

  @override
  State<PasswordReveal> createState() => _PasswordRevealState();
}

class _PasswordRevealState extends State<PasswordReveal> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.builder(false, null);
    return widget.builder(
      _hidden,
      IconButton(
        icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
        tooltip: _hidden ? 'Show password' : 'Hide password',
        onPressed: () => setState(() => _hidden = !_hidden),
      ),
    );
  }
}

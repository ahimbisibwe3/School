import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/phone_number.dart';
import '../../providers/auth_provider.dart';

part 'phone_prompt_save.dart';

/// Asks a signed-in staff member who has no phone number on file to add one.
/// It stays until a number is saved; "Not now" hides it until the next
/// sign-in. Every staff member, Director downwards, has a phone, so the
/// Principal can reach them.
class PhonePrompt extends StatelessWidget {
  final Widget child;

  const PhonePrompt({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return PhonePromptBar(
      needed: auth.needsPhone,
      onSave: auth.saveOwnPhone,
      child: child,
    );
  }
}

/// The bar itself, kept apart from the provider so it can be tested.
class PhonePromptBar extends StatefulWidget {
  final bool needed;
  final Future<void> Function(String phone) onSave;
  final Widget child;

  const PhonePromptBar({
    super.key,
    required this.needed,
    required this.onSave,
    required this.child,
  });

  @override
  State<PhonePromptBar> createState() => _PhonePromptBarState();
}

class _PhonePromptBarState extends State<PhonePromptBar> {
  final _phone = TextEditingController();
  bool _hidden = false;
  bool _saving = false;
  String? _error;

  @override
  void didUpdateWidget(PhonePromptBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Once a number is saved or the person signs out, the next sign-in starts
    // fresh.
    if (!widget.needed) _hidden = false;
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The child keeps the same place in the tree whether or not the bar shows,
    // or the router would be rebuilt and lose its place.
    final show = widget.needed && !_hidden;
    return Column(
      children: [
        show ? _bar(context) : const SizedBox.shrink(),
        // The bar already clears the status bar, so the screen below must not.
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: show,
            child: widget.child,
          ),
        ),
      ],
    );
  }
}

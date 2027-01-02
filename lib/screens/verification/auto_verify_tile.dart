import 'package:material_ui/material_ui.dart';
import '../../core/errors/app_failure.dart';
import '../../data/models/pending_action.dart';
import '../../data/repositories/verification_repository.dart';

/// Turning on doesn't approve what is waiting.
class AutoVerifyTile extends StatefulWidget {
  final Senior senior;

  const AutoVerifyTile({super.key, required this.senior});

  @override
  State<AutoVerifyTile> createState() => _AutoVerifyTileState();
}

class _AutoVerifyTileState extends State<AutoVerifyTile> {
  final _repository = VerificationRepository();
  late final _on = _repository.watchAutoVerify(widget.senior);

  Future<void> _set(bool on) async {
    try {
      await _repository.setAutoVerify(widget.senior, on);
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
        stream: _on,
        builder: (context, snapshot) => SwitchListTile(
          title: Text(
            widget.senior == Senior.principal
                ? 'Auto-verify the Deputy'
                : widget.senior == Senior.registrar
                    ? 'Auto-verify Deputy Registrars'
                    : 'Auto-verify assistants',
          ),
          subtitle: Text(
            snapshot.data == false
                ? 'Off: changes wait for your approval.'
                : 'On: changes take effect at once.',
          ),
          value: snapshot.data ?? true,
          onChanged: snapshot.hasData ? _set : null,
        ),
      );
}

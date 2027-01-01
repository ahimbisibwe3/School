import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../data/services/notification_service.dart';
import '../../../data/services/student_account_api.dart';

/// The way into the suggestion box, with a banner when a reply is waiting.
/// Also lets this phone get the box's private alerts (they never carry text).
class SuggestionBoxTile extends StatefulWidget {
  const SuggestionBoxTile({super.key});

  @override
  State<SuggestionBoxTile> createState() => _SuggestionBoxTileState();
}

class _SuggestionBoxTileState extends State<SuggestionBoxTile> {
  int _unread = 0;
  StudentAccountApi? _api;
  NotificationService? _push;

  @override
  void initState() {
    super.initState();
    _check();
    _registerPush();
  }

  @override
  void dispose() {
    _api?.close();
    if (_push != null) unawaited(_push!.dispose());
    super.dispose();
  }

  Future<void> _check() async {
    try {
      _api ??= StudentAccountApi();
      final list = await _api!.mySuggestions();
      if (mounted) setState(() => _unread = list.where((s) => s.unread).length);
    } catch (_) {
      // The box is still there; the banner just stays hidden.
    }
  }

  Future<void> _registerPush() async {
    try {
      _push ??= NotificationService();
      await _push!.registerDevice();
    } catch (_) {
      // Push is extra; the banner still shows on the next visit.
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      color: _unread > 0 ? scheme.primaryContainer : null,
      child: ListTile(
        leading: Icon(_unread > 0 ? Icons.mark_email_unread : Icons.lightbulb_outline),
        title: const Text('Suggestion box'),
        subtitle: Text(_unread > 0
            ? '$_unread new ${_unread == 1 ? 'reply' : 'replies'} from the school'
            : 'Write to the Registrar, Principal, Deputy or a tutor'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          await context.push(AppRoutes.studentSuggestions);
          _check();
        },
      ),
    );
  }
}

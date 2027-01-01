import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/user_role.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/staff_access.dart';
import '../../data/models/suggestion.dart';
import '../../data/repositories/suggestion_repository.dart';
import '../../data/services/student_account_api.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';
import 'suggestion_widgets.dart';

part 'suggestion_inbox_screen_widgets.dart';
part 'suggestion_inbox_screen_mark_seen.dart';

/// Which box this person reads: the Registrar's desk (with assistants), the
/// Principal's, the Deputy's, or a tutor's own. Null for anyone else.
String? suggestionBoxRole(AuthProvider auth) {
  if (auth.isUsableTutorSession) return 'tutor';
  if (!auth.isUsableStaffSession) return null;
  final access = StaffAccess(
    auth.resolvedRole,
    roles: auth.staffAccount?.roles ?? const [],
  );
  if (!access.canUseSuggestionBox) return null;
  if (access.isRegistrarDuty) return 'registrar';
  return auth.resolvedRole == UserRole.deputyPrincipal
      ? 'deputyPrincipal'
      : 'principal';
}

/// One message and its replies, for the person it was written to.
class SuggestionThreadScreen extends StatefulWidget {
  final String id;
  const SuggestionThreadScreen({super.key, required this.id});

  @override
  State<SuggestionThreadScreen> createState() => _SuggestionThreadScreenState();
}

class _SuggestionThreadScreenState extends State<SuggestionThreadScreen> {
  final _repository = SuggestionRepository();
  late final _one = _repository.watchOne(widget.id);
  late final _replies = _repository.watchReplies(widget.id);
  final _api = StudentAccountApi();
  bool _marked = false;

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<Suggestion?>(
        stream: _one,
        builder: (context, one) {
          final s = one.data;
          if (s == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Suggestion box')),
              body: one.connectionState == ConnectionState.waiting
                  ? const AppLoadingIndicator()
                  : const AppEmptyState(
                      icon: Icons.mail_outline,
                      title: 'Not found',
                      message: 'This message is not available to you.',
                    ),
            );
          }
          WidgetsBinding.instance.addPostFrameCallback((_) => _markSeen(s));
          return Scaffold(
            appBar: AppBar(
              title: Text(s.subject, overflow: TextOverflow.ellipsis),
              actions: [
                if (!s.isWithdrawn)
                  TextButton(
                    onPressed: () => _status(s.isResolved ? 'seen' : 'resolved'),
                    child: Text(s.isResolved ? 'Reopen' : 'Mark resolved'),
                  ),
              ],
            ),
            body: Column(
              children: [
                Expanded(
                  child: StreamBuilder<List<SuggestionReply>>(
                    stream: _replies,
                    builder: (context, snap) => ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        SuggestionMessage(
                          name: s.fromName,
                          body: s.body,
                          time: s.createdAt,
                        ),
                        for (final r in snap.data ?? const <SuggestionReply>[])
                          SuggestionMessage(
                            name: r.fromName,
                            body: r.body,
                            time: r.createdAt,
                            fromSchool: r.fromSchool,
                          ),
                      ],
                    ),
                  ),
                ),
                if (s.isWithdrawn)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('The sender withdrew this message.'),
                  )
                else
                  SuggestionReplyBox(
                    onSend: (text) => _api.staffReplyToSuggestion(s.id, text),
                  ),
              ],
            ),
          );
        },
      );
}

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

/// The suggestion box for the Registrar, Principal, Deputy and tutors.
class SuggestionInboxScreen extends StatelessWidget {
  const SuggestionInboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final role = suggestionBoxRole(context.watch<AuthProvider>());
    if (role == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Suggestion box')),
        body: const AppEmptyState(
          icon: Icons.lock_outline,
          title: 'Not available',
          message: 'The suggestion box is not open to your position.',
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Suggestion box')),
      body: StreamBuilder<List<Suggestion>>(
        stream: SuggestionRepository().watchInbox(role),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppErrorDisplay(failure: UnknownFailure(snapshot.error.toString()));
          }
          if (!snapshot.hasData) return const AppLoadingIndicator();
          final items = snapshot.data!;
          if (items.isEmpty) {
            return const AppEmptyState(
              icon: Icons.inbox_outlined,
              title: 'Nothing here',
              message: 'Messages from students and parents will appear here.',
            );
          }
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final s = items[i];
              return ListTile(
                leading: Icon(s.status == 'open'
                    ? Icons.mark_email_unread_outlined
                    : s.isResolved
                        ? Icons.check_circle_outline
                        : Icons.mail_outline),
                title: Text(
                  s.subject,
                  style: TextStyle(
                    fontWeight: s.status == 'open' ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                subtitle: Text(
                  '${s.fromName} · ${suggestionWhen(s.createdAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(Suggestion.statusLabel(s.status),
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => SuggestionThreadScreen(id: s.id),
                )),
              );
            },
          );
        },
      ),
    );
  }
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

  // Opening an unread message marks it seen; the sender can then see that.
  void _markSeen(Suggestion s) {
    if (_marked || s.status != 'open') return;
    _marked = true;
    _api.setSuggestionStatus(s.id, 'seen').catchError((_) {});
  }

  Future<void> _status(String status) async {
    try {
      await _api.setSuggestionStatus(widget.id, status);
    } on AppFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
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

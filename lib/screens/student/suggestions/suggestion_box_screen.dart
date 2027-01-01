import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/suggestion.dart';
import '../../../data/services/student_account_api.dart';
import '../../suggestions/suggestion_widgets.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';

part 'suggestion_box_screen_list.dart';
part 'suggestion_box_screen_write.dart';
part 'suggestion_box_screen_thread.dart';

/// The suggestion box, for a student or a parent: write to the Registrar, the
/// Principal, the Deputy or a tutor of the class, and read the answers.
class SuggestionBoxScreen extends StatefulWidget {
  const SuggestionBoxScreen({super.key});

  @override
  State<SuggestionBoxScreen> createState() => _SuggestionBoxScreenState();
}

class _WriteScreen extends StatefulWidget {
  final StudentAccountApi api;
  const _WriteScreen({required this.api});

  @override
  State<_WriteScreen> createState() => _WriteScreenState();
}

class _ThreadScreen extends StatefulWidget {
  final StudentAccountApi api;
  final Suggestion suggestion;
  const _ThreadScreen({required this.api, required this.suggestion});

  @override
  State<_ThreadScreen> createState() => _ThreadScreenState();
}

class _ThreadScreenState extends State<_ThreadScreen> {
  late Suggestion _s = widget.suggestion;

  @override
  void initState() {
    super.initState();
    if (_s.unread) widget.api.markSuggestionSeen(_s.id).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(_s.subject, overflow: TextOverflow.ellipsis),
          actions: [
            if (!_s.isWithdrawn)
              IconButton(
                tooltip: 'Withdraw',
                icon: const Icon(Icons.undo),
                onPressed: _withdraw,
              ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(12),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${_s.toLabel} · ${Suggestion.statusLabel(_s.status)}',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ),
                    SuggestionMessage(
                      name: 'You',
                      body: _s.body,
                      time: _s.createdAt,
                    ),
                    for (final r in _s.replies)
                      SuggestionMessage(
                        name: r.fromSchool ? r.fromName : 'You',
                        body: r.body,
                        time: r.createdAt,
                        fromSchool: r.fromSchool,
                      ),
                  ],
                ),
              ),
            ),
            if (_s.isWithdrawn)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('You withdrew this message.'),
              )
            else
              SuggestionReplyBox(
                hint: 'Write a message',
                onSend: (text) async {
                  await widget.api.replyToSuggestion(_s.id, text);
                  await _refresh();
                },
              ),
          ],
        ),
      );
}

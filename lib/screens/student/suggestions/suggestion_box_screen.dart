import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/suggestion.dart';
import '../../../data/services/student_account_api.dart';
import '../../suggestions/suggestion_widgets.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';

/// The suggestion box, for a student or a parent: write to the Registrar, the
/// Principal, the Deputy or a tutor of the class, and read the answers.
class SuggestionBoxScreen extends StatefulWidget {
  const SuggestionBoxScreen({super.key});

  @override
  State<SuggestionBoxScreen> createState() => _SuggestionBoxScreenState();
}

class _SuggestionBoxScreenState extends State<SuggestionBoxScreen> {
  final _api = StudentAccountApi();
  late Future<List<Suggestion>> _future = _api.mySuggestions();

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  void _reload() => setState(() => _future = _api.mySuggestions());

  Future<void> _write() async {
    final sent = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => _WriteScreen(api: _api),
    ));
    if (sent == true) _reload();
  }

  Future<void> _open(Suggestion s) async {
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => _ThreadScreen(api: _api, suggestion: s),
    ));
    _reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Suggestion box')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _write,
          icon: const AppIcon(AppIcons.pencil),
          label: const Text('Write'),
        ),
        body: FutureBuilder<List<Suggestion>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              final e = snapshot.error;
              return AppErrorDisplay(
                failure: e is AppFailure ? e : UnknownFailure(e.toString()),
              );
            }
            if (!snapshot.hasData) return const AppLoadingIndicator();
            final items = snapshot.data!;
            if (items.isEmpty) {
              return const AppEmptyState(
                icon: Icons.lightbulb_outline,
                title: 'Suggestion box',
                message: 'Write to the school about anything: a worry, an '
                    'idea or a problem. Only the person you choose reads it.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final s = items[i];
                return ListTile(
                  leading: Icon(s.unread
                      ? Icons.mark_email_unread_outlined
                      : Icons.mail_outline),
                  title: Text(
                    s.subject,
                    style: TextStyle(
                      fontWeight: s.unread ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  subtitle: Text(
                    '${s.toLabel} · ${Suggestion.statusLabel(s.status)}'
                    '${s.unread ? ' · New reply' : ''}',
                  ),
                  onTap: () => _open(s),
                );
              },
            );
          },
        ),
      );
}

class _WriteScreen extends StatefulWidget {
  final StudentAccountApi api;
  const _WriteScreen({required this.api});

  @override
  State<_WriteScreen> createState() => _WriteScreenState();
}

class _WriteScreenState extends State<_WriteScreen> {
  final _form = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _body = TextEditingController();
  late final Future<List<SuggestionRecipient>> _recipients =
      widget.api.suggestionRecipients();
  String? _to;
  bool _busy = false;

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  String _label(SuggestionRecipient r) => r.role == 'tutor'
      ? 'Tutor ${r.name}'
      : '${Suggestion.roleLabel(r.role)[0].toUpperCase()}'
          '${Suggestion.roleLabel(r.role).substring(1)}';

  Future<void> _send() async {
    if (!_form.currentState!.validate() || _to == null) return;
    setState(() => _busy = true);
    try {
      await widget.api.sendSuggestion(
        toUid: _to!,
        subject: _subject.text.trim(),
        body: _body.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on AppFailure catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('New message')),
        body: FutureBuilder<List<SuggestionRecipient>>(
          future: _recipients,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              final e = snapshot.error;
              return AppErrorDisplay(
                failure: e is AppFailure ? e : UnknownFailure(e.toString()),
              );
            }
            if (!snapshot.hasData) return const AppLoadingIndicator();
            return Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  DropdownButtonFormField<String>(
                    value: _to,
                    decoration: const InputDecoration(labelText: 'Write to'),
                    items: [
                      for (final r in snapshot.data!)
                        DropdownMenuItem(value: r.uid, child: Text(_label(r))),
                    ],
                    onChanged: (v) => setState(() => _to = v),
                    validator: (v) => v == null ? 'Choose who to write to' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _subject,
                    maxLength: 100,
                    decoration: const InputDecoration(labelText: 'Title'),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Enter a title' : null,
                  ),
                  TextFormField(
                    controller: _body,
                    maxLength: 2000,
                    minLines: 5,
                    maxLines: 12,
                    decoration: const InputDecoration(
                      labelText: 'Your message',
                      alignLabelWithHint: true,
                    ),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Write your message' : null,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Only the person you choose can read this. You can send '
                    '3 a day.',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy ? null : _send,
                    child: const Text('Send'),
                  ),
                ],
              ),
            );
          },
        ),
      );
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

  Future<void> _refresh() async {
    final all = await widget.api.mySuggestions();
    final found = all.where((x) => x.id == _s.id);
    if (found.isNotEmpty && mounted) setState(() => _s = found.first);
  }

  Future<void> _withdraw() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Withdraw this message?'),
        content: const Text('The person it was written to will no longer see it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Withdraw'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.api.withdrawSuggestion(_s.id);
      if (mounted) Navigator.of(context).pop();
    } on AppFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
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

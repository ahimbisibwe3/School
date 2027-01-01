part of 'suggestion_box_screen.dart';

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
                    initialValue: _to,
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

part of 'suggestion_box_screen.dart';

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

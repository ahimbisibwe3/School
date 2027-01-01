part of 'suggestion_inbox_screen.dart';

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

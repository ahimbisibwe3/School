import 'package:material_ui/material_ui.dart';

import '../../data/repositories/safety_repository.dart';

/// People whose memos this person has blocked.
class BlockedSendersScreen extends StatefulWidget {
  const BlockedSendersScreen({super.key});

  @override
  State<BlockedSendersScreen> createState() => _BlockedSendersScreenState();
}

class _BlockedSendersScreenState extends State<BlockedSendersScreen> {
  final _repository = SafetyRepository();
  late final _blocked = _repository.watchBlocked();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Blocked senders')),
        body: StreamBuilder<Map<String, String>>(
          stream: _blocked,
          builder: (context, snapshot) {
            final blocked = snapshot.data ?? const <String, String>{};
            if (blocked.isEmpty) {
              return const Center(child: Text('Nobody is blocked.'));
            }
            return ListView(
              children: [
                for (final entry in blocked.entries)
                  ListTile(
                    title: Text(entry.value),
                    trailing: TextButton(
                      onPressed: () => _repository.unblock(entry.key),
                      child: const Text('Unblock'),
                    ),
                  ),
              ],
            );
          },
        ),
      );
}

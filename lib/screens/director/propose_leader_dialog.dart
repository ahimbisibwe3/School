import 'package:material_ui/material_ui.dart';

import '../../data/models/leader_replacement.dart';
import '../../data/models/staff_account.dart';

/// Picks the new Leading Director. Pops with (uid, note).
class ProposeLeaderDialog extends StatefulWidget {
  final List<StaffAccount> candidates;

  const ProposeLeaderDialog({super.key, required this.candidates});

  @override
  State<ProposeLeaderDialog> createState() => _ProposeLeaderDialogState();
}

class _ProposeLeaderDialogState extends State<ProposeLeaderDialog> {
  final _note = TextEditingController();
  String? _candidate;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Replace the Leading Director'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Use this only if the Leading Director\'s account is '
                'lost. Every other Director must approve.'),
            DropdownButtonFormField<String>(
              initialValue: _candidate,
              isExpanded: true,
              decoration:
                  const InputDecoration(labelText: 'New Leading Director'),
              items: [
                for (final s in widget.candidates)
                  DropdownMenuItem(value: s.id, child: Text(s.name)),
              ],
              onChanged: (v) => setState(() => _candidate = v),
            ),
            TextField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
              maxLength: LeaderReplacement.maxNote,
              minLines: 1,
              maxLines: 4,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: _candidate == null
                ? null
                : () => Navigator.pop(
                      context,
                      (_candidate!, _note.text.trim()),
                    ),
            child: const Text('Propose'),
          ),
        ],
      );
}

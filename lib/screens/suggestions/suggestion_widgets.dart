import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/suggestion.dart';

String suggestionWhen(DateTime t) => DateFormat('d MMM, HH:mm').format(t);

/// One message in a thread; the school's are tinted so they stand apart.
class SuggestionMessage extends StatelessWidget {
  final String name;
  final String body;
  final DateTime time;
  final bool fromSchool;

  const SuggestionMessage({
    super.key,
    required this.name,
    required this.body,
    required this.time,
    this.fromSchool = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: fromSchool ? scheme.secondaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$name · ${suggestionWhen(time)}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 6),
            SelectableText(body),
          ],
        ),
      ),
    );
  }
}

/// The text box and Send button under a thread.
class SuggestionReplyBox extends StatefulWidget {
  final Future<void> Function(String text) onSend;
  final String hint;

  const SuggestionReplyBox({super.key, required this.onSend, this.hint = 'Write a reply'});

  @override
  State<SuggestionReplyBox> createState() => _SuggestionReplyBoxState();
}

class _SuggestionReplyBoxState extends State<SuggestionReplyBox> {
  final _text = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      await widget.onSend(text);
      _text.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  maxLength: 2000,
                  minLines: 1,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: widget.hint,
                    counterText: '',
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Send',
                onPressed: _busy ? null : _send,
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      );
}

class SuggestionStatusChip extends StatelessWidget {
  final String status;
  const SuggestionStatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) =>
      Chip(label: Text(Suggestion.statusLabel(status)));
}

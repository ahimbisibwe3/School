part of 'suggestion_widgets.dart';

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

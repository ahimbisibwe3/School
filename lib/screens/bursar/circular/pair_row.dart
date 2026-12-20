import 'package:material_ui/material_ui.dart';

/// Two fields side by side with a remove button: a fee line, an instalment,
/// a requirement or an item owed.
class PairRow extends StatelessWidget {
  final TextEditingController first;
  final TextEditingController second;
  final String firstLabel;
  final String secondLabel;
  final bool secondIsNumber;
  final VoidCallback? onRemove;
  final ValueChanged<String>? onChanged;

  const PairRow({
    super.key,
    required this.first,
    required this.second,
    required this.firstLabel,
    required this.secondLabel,
    this.secondIsNumber = false,
    this.onRemove,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onRemove != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: TextField(
              controller: first,
              enabled: enabled,
              decoration: InputDecoration(labelText: firstLabel),
              onChanged: onChanged,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: TextField(
              controller: second,
              enabled: enabled,
              keyboardType: secondIsNumber ? TextInputType.number : null,
              decoration: InputDecoration(labelText: secondLabel),
              onChanged: onChanged,
            ),
          ),
          IconButton(
            tooltip: 'Remove',
            icon: const Icon(Icons.close),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

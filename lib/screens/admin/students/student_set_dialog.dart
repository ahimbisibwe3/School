import 'package:material_ui/material_ui.dart';

import '../../../data/models/intake.dart';

/// What the Registrar or secretary typed: a blank set or NSIN clears it.
typedef SetAndNsin = ({num? setNumber, String uhpabNsin});

/// Asks for the student's set and UHPAB NSIN; null if cancelled.
Future<SetAndNsin?> askSetAndNsin(
  BuildContext context, {
  num? setNumber,
  String? uhpabNsin,
}) =>
    showDialog<SetAndNsin>(
      context: context,
      builder: (_) =>
          _SetAndNsinDialog(setNumber: setNumber, uhpabNsin: uhpabNsin),
    );

class _SetAndNsinDialog extends StatefulWidget {
  final num? setNumber;
  final String? uhpabNsin;
  const _SetAndNsinDialog({this.setNumber, this.uhpabNsin});

  @override
  State<_SetAndNsinDialog> createState() => _SetAndNsinDialogState();
}

class _SetAndNsinDialogState extends State<_SetAndNsinDialog> {
  late final _set = TextEditingController(
    text: widget.setNumber == null ? '' : Intake.formatSet(widget.setNumber!),
  );
  late final _nsin = TextEditingController(text: widget.uhpabNsin ?? '');
  String? _error;

  @override
  void dispose() {
    _set.dispose();
    _nsin.dispose();
    super.dispose();
  }

  void _submit() {
    final setText = _set.text.trim();
    final set = setText.isEmpty ? null : num.tryParse(setText);
    if (setText.isNotEmpty && (set == null || set < 1 || set > 999)) {
      setState(() => _error = 'The set must be a number from 1 to 999.');
      return;
    }
    final nsin = _nsin.text.trim().toUpperCase();
    if (nsin.isNotEmpty && (nsin.length < 3 || nsin.length > 30)) {
      setState(() => _error = 'The UHPAB NSIN is 3 to 30 characters.');
      return;
    }
    Navigator.of(context).pop((setNumber: set, uhpabNsin: nsin));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Set and UHPAB NSIN'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _set,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Set'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _nsin,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'UHPAB NSIN (when UHPAB issues it)',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}

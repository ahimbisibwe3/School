import 'package:material_ui/material_ui.dart';

import '../../../data/models/intake.dart';

/// What the Registrar or secretary typed: a blank set or HTIN clears it.
/// [programmeCode] is set only when the Registrar typed one for the first time.
typedef SetAndHtin = ({num? setNumber, String htin, String? programmeCode});

/// Asks for the student's set and HTIN; null if cancelled. [htinPrefix] is the
/// suggested front of the HTIN (null when a code is missing); with
/// [askProgrammeCode] the Registrar can type the programme code that is.
Future<SetAndHtin?> askSetAndHtin(
  BuildContext context, {
  num? setNumber,
  String? htin,
  String? htinPrefix,
  bool askProgrammeCode = false,
}) =>
    showDialog<SetAndHtin>(
      context: context,
      builder: (_) => _SetAndHtinDialog(
        setNumber: setNumber,
        htin: htin,
        htinPrefix: htinPrefix,
        askProgrammeCode: askProgrammeCode,
      ),
    );

class _SetAndHtinDialog extends StatefulWidget {
  final num? setNumber;
  final String? htin;
  final String? htinPrefix;
  final bool askProgrammeCode;
  const _SetAndHtinDialog({
    this.setNumber,
    this.htin,
    this.htinPrefix,
    this.askProgrammeCode = false,
  });

  @override
  State<_SetAndHtinDialog> createState() => _SetAndHtinDialogState();
}

class _SetAndHtinDialogState extends State<_SetAndHtinDialog> {
  late final _set = TextEditingController(
    text: widget.setNumber == null ? '' : Intake.formatSet(widget.setNumber!),
  );
  late final _htin = TextEditingController(
    text: (widget.htin ?? '').isNotEmpty
        ? widget.htin
        : widget.htinPrefix ?? '',
  );
  final _programme = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _set.dispose();
    _htin.dispose();
    _programme.dispose();
    super.dispose();
  }

  void _submit() {
    final setText = _set.text.trim();
    final set = setText.isEmpty ? null : num.tryParse(setText);
    if (setText.isNotEmpty && (set == null || set < 1 || set > 999)) {
      setState(() => _error = 'The set must be a number from 1 to 999.');
      return;
    }
    var htin = _htin.text.trim().toUpperCase();
    // Only the suggested front, no serial typed yet: nothing to save.
    if (htin == widget.htinPrefix) htin = '';
    if (htin.isNotEmpty && (htin.length < 3 || htin.length > 30)) {
      setState(() => _error = 'The HTIN is 3 to 30 characters.');
      return;
    }
    final programme = _programme.text.trim().toUpperCase();
    Navigator.of(context).pop((
      setNumber: set,
      htin: htin,
      programmeCode: programme.isEmpty ? null : programme,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Set and HTIN'),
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
            controller: _htin,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: 'HTIN (when UHPAB issues it)',
              helperText: widget.htinPrefix == null
                  ? null
                  : 'Add the serial UHPAB gave, e.g. ${widget.htinPrefix}001',
            ),
          ),
          if (widget.askProgrammeCode && widget.htinPrefix == null) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _programme,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Programme code in the HTIN (e.g. DNE)',
                helperText: 'Saved once, so the HTIN can be suggested.',
              ),
            ),
          ],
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

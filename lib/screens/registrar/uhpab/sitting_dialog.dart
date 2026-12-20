import 'package:material_ui/material_ui.dart';
import '../../../data/models/uhpab.dart';

/// What the Registrar typed for one sitting of a paper.
typedef SittingEntry = ({bool missed, double? mark});

/// Records one sitting of [paperName], or corrects its mark. Returns null if
/// cancelled. [attempt] is the attempt a mark would be; null when correcting,
/// where the paper can only have a mark.
class SittingDialog extends StatefulWidget {
  final String paperName;
  final int? attempt;
  final double? currentMark;

  const SittingDialog({
    super.key,
    required this.paperName,
    this.attempt,
    this.currentMark,
  });

  @override
  State<SittingDialog> createState() => _SittingDialogState();
}

class _SittingDialogState extends State<SittingDialog> {
  final _form = GlobalKey<FormState>();
  late final _mark = TextEditingController(
    text: widget.currentMark == null
        ? ''
        : (widget.currentMark! == widget.currentMark!.roundToDouble()
            ? widget.currentMark!.toStringAsFixed(0)
            : widget.currentMark!.toStringAsFixed(1)),
  );
  bool _missed = false;

  bool get _correcting => widget.currentMark != null;

  @override
  void dispose() {
    _mark.dispose();
    super.dispose();
  }

  void _save() {
    if (!_missed && !_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      (
        missed: _missed,
        mark: _missed ? null : double.parse(_mark.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final attempt = widget.attempt;
    return AlertDialog(
      title: Text(widget.paperName),
      scrollable: true,
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (attempt != null && !_missed)
              Text('This is attempt $attempt.'),
            if (!_correcting)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Missed: the student did not sit it'),
                subtitle: const Text('A missed paper uses no attempt.'),
                value: _missed,
                onChanged: (value) => setState(() => _missed = value),
              ),
            if (!_missed)
              TextFormField(
                controller: _mark,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'UHPAB mark out of 100',
                  helperText: 'Below ${kUhpabPass.toStringAsFixed(0)} is a fail.',
                ),
                validator: (v) => UhpabUnit.markError(v ?? ''),
              ),
            if (!_missed)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'Saved as a draft in the student\'s UHPAB results, hidden '
                  'until published.',
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _save,
          child: Text(_correcting ? 'Correct' : 'Save'),
        ),
      ],
    );
  }
}

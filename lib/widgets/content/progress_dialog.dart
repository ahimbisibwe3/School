import 'package:material_ui/material_ui.dart';

import '../../data/models/topic_progress.dart';

/// Mark progress; returns the percentage or null.
class ProgressDialog extends StatefulWidget {
  final String title;
  final int percent;

  const ProgressDialog({super.key, required this.title, required this.percent});

  @override
  State<ProgressDialog> createState() => _ProgressDialogState();
}

class _ProgressDialogState extends State<ProgressDialog> {
  late int _percent = widget.percent;

  // What to go back to when "Finished" is switched off again.
  late int _unfinished = widget.percent < 100 ? widget.percent : 0;

  void _set(int value) => setState(() {
        _percent = value;
        if (value < 100) _unfinished = value;
      });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Finished'),
            value: _percent >= 100,
            onChanged: (on) => _set(on ? 100 : _unfinished),
          ),
          Text(progressLabel(_percent)),
          Slider(
            value: _percent.toDouble(),
            max: 100,
            divisions: 100,
            label: '$_percent%',
            onChanged: (v) => _set(v.round()),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_percent),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

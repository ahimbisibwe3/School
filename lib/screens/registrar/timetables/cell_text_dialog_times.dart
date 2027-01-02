// ignore_for_file: invalid_use_of_protected_member
part of 'cell_text_dialog.dart';

/// `8:00`, `14:30`.
String clockText(int minutes) =>
    '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}';

extension _CellTextDialogStateTimes on _CellTextDialogState {
  Future<void> _pickTime({required bool isStart}) async {
    final current = (isStart ? _start : _end) ?? _start ?? 8 * 60;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (time == null || !mounted) return;
    setState(() {
      final minutes = time.hour * 60 + time.minute;
      if (isStart) {
        _start = minutes;
      } else {
        _end = minutes;
      }
      if (_start != null && _end != null) {
        _controller.text = '${clockText(_start!)} – ${clockText(_end!)}';
      }
    });
  }

  Widget _timesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Set the times so that lessons in this row can be reminded.',
          style: TextStyle(fontSize: 12),
        ),
        TextButton.icon(
          onPressed: () => _pickTime(isStart: true),
          icon: const Icon(Icons.schedule),
          label: Text(_start == null ? 'Starts' : 'Starts ${clockText(_start!)}'),
        ),
        TextButton.icon(
          onPressed: () => _pickTime(isStart: false),
          icon: const Icon(Icons.schedule),
          label: Text(_end == null ? 'Ends' : 'Ends ${clockText(_end!)}'),
        ),
      ],
    );
  }

  void _done() {
    final messenger = ScaffoldMessenger.of(context);
    if (_start != null && _end != null && _end! <= _start!) {
      messenger.showSnackBar(
        const SnackBar(content: Text('The end must be after the start.')),
      );
      return;
    }
    final text = _controller.text;
    Navigator.of(context).pop((
      text: text,
      subjectId: text == _subjectName ? _subjectId : '',
      start: _start,
      end: _end,
    ));
  }
}

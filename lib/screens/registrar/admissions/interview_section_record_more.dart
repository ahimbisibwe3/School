part of 'interview_section.dart';

extension _InterviewSectionStateRecordMore on _InterviewSectionState {
  /// The mark out of 100, or null if the Registrar cancels.
  Future<num?> _askScore() async {
    final controller = TextEditingController(
      text: _score == null ? '' : '$_score',
    );
    String? error;
    final score = await showDialog<num>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setInner) => AlertDialog(
          title: const Text('Interview score'),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Score out of 100',
              errorText: error,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final value = num.tryParse(controller.text.trim());
                if (value == null ||
                    value < 0 ||
                    value > 100 ||
                    (value * 10).round() != value * 10) {
                  setInner(() => error = 'Enter 0 to 100, one decimal at most.');
                  return;
                }
                Navigator.pop(ctx, value);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    return score;
  }
}

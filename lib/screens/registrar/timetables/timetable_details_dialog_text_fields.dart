part of 'timetable_details_dialog.dart';

extension _DetailsTextFields on _DetailsDialogState {
  List<Widget> _textFields() {
    return [
      TextField(
        controller: _title,
        maxLength: 120,
        decoration: InputDecoration(
          labelText: 'Title',
          errorText: _titleError,
          border: const OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _subtitle,
        maxLength: 200,
        decoration: const InputDecoration(
          labelText: 'Subtitle (optional)',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _year,
        maxLength: 20,
        decoration: const InputDecoration(
          labelText: 'Academic year, e.g. 2026/27',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 8),
    ];
  }
}

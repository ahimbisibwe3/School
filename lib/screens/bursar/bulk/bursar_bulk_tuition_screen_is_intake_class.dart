part of 'bursar_bulk_tuition_screen.dart';

extension _BursarBulkTuitionScreenStateIsIntakeClass on _BursarBulkTuitionScreenState {
  bool get _isIntakeClass => _year == 1 && _semester == 1;

  void _clearEdits() {
    for (final l in _lines) {
      l.dispose();
    }
    for (final r in _requirements) {
      r.dispose();
    }
    for (final r in _newItems) {
      r.dispose();
    }
    _lines.clear();
    _requirements.clear();
    _newItems.clear();
  }

  int get _total => ClassSetup.sum([for (final l in _lines) l.line]);
}

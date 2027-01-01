// ignore_for_file: invalid_use_of_protected_member
part of 'bulk_students_screen.dart';

extension _BulkStudentsScreenStateRow on _BulkStudentsScreenState {
  Widget _row(StudentEntry e) {
    final s = e.student!;
    final mark = _marks?[e.admissionNumber];
    final status = e.currentFeeStatus?.label ?? 'No fee record';
    return CheckboxListTile(
      controlAffinity: ListTileControlAffinity.leading,
      value: _selected.contains(s.id),
      onChanged: _busy
          ? null
          : (v) => setState(() {
                v == true ? _selected.add(s.id) : _selected.remove(s.id);
              }),
      title: Text(e.name),
      subtitle: Text(
        '${e.admissionNumber} · $status'
        '${widget.group == null ? ' · ${courseOf(s.programType)} Y${s.year} S${s.semester}' : ''}'
        '${_sort == _Sort.performance ? (mark == null ? ' · no marks yet' : ' · ${mark.toStringAsFixed(1)}') : ''}',
      ),
    );
  }

  Widget? _bottomBar() {
    final chosen = _chosen(_lastShown).length;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: _busy
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LinearProgressIndicator(value: _total == 0 ? null : _done / _total),
                  const SizedBox(height: 8),
                  Text('Placing students: $_done of $_total'),
                ],
              )
            : FilledButton.icon(
                onPressed: chosen == 0 ? null : _place,
                icon: const Icon(Icons.local_hospital_outlined),
                label: Text(chosen == 0
                    ? 'Mark students to place'
                    : 'Place $chosen student${chosen == 1 ? '' : 's'}'),
              ),
      ),
    );
  }
}

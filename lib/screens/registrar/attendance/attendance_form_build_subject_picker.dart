// ignore_for_file: invalid_use_of_protected_member
part of 'attendance_screen.dart';

extension _AttendanceFormBuildSubjectPicker on _AttendanceScreenState {
  Widget _buildSubjectPicker() {
    return FutureBuilder<List<Subject>>(
      key: ValueKey(_track),
      future: _subjects,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('Could not load the course units.');
        }
        if (!snapshot.hasData) return const LinearProgressIndicator();
        final units = [
          for (final s in snapshot.data!)
            if (s.year == _year && s.semester == _semester) s,
        ]..sort((a, b) => a.name.compareTo(b.name));
        if (units.isEmpty) {
          return const Text(
            'No course units for this class. Add them in Academic Structure.',
          );
        }
        final selected = units.any((s) => s.id == _subject?.id)
            ? _subject!.id
            : null;
        return DropdownButtonFormField<String>(
          key: ValueKey('$_year-$_semester-$selected'),
          initialValue: selected,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Course unit'),
          items: [
            for (final unit in units)
              DropdownMenuItem(
                value: unit.id,
                child: Text(unit.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (id) => _loadClass(units.firstWhere((s) => s.id == id)),
        );
      },
    );
  }

  Widget _buildRow(AttendanceRow row) {
    final percent = row.percent;
    final low = percent != null && percent < kAttendanceMinimum;
    return Padding(
      key: ValueKey(row.admissionNumber),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text('${row.admissionNumber}${row.isChanged ? ' · Not saved' : ''}'),
                if (low)
                  Text(
                    'Below ${kAttendanceMinimum.toInt()}%',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 100,
            child: TextField(
              controller: row.field,
              enabled: _canEdit && !_busy,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Percent',
                suffixText: '%',
                errorText: row.error,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ),
    );
  }
}

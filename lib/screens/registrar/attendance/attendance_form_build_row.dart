// ignore_for_file: invalid_use_of_protected_member

part of 'attendance_screen.dart';

extension _AttendanceFormBuildRow on _AttendanceScreenState {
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

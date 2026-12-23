// ignore_for_file: invalid_use_of_protected_member
part of 'bursar_students_screen.dart';

extension _BursarStudentTile on _BursarStudentsScreenState {
  Widget _tile(BuildContext context, StudentEntry entry) {
    final fee = _pick(entry);
    final type = entry.programType;
    final ids = [
      if (entry.admissionNumber.isNotEmpty) entry.admissionNumber,
      if (entry.paymentNumber.isNotEmpty) entry.paymentNumber,
    ].join(' · ');
    final where = [
      if (entry.setNumber != null) 'Set ${SetKey.numberText(entry.setNumber!)}',
      if (type != null) kTrackDefinitions[type]!.label.split(' – ').last,
      if (entry.year != null) 'Y${entry.year} S${entry.semester}',
    ].join(' · ');
    final lines = [
      ids,
      where,
      fee == null ? 'No fee record' : 'Balance ${formatUgx(fee.balance)}',
    ].where((l) => l.isNotEmpty).join('\n');
    final status = entry.status;
    return ListTile(
      title: Text(entry.name),
      subtitle: Text(lines),
      isThreeLine: true,
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (fee != null) FeeStatusLabel(fee.status),
          if (status != null && status != StudentStatus.active)
            Text(
              status.label,
              style: Theme.of(context).textTheme.labelSmall,
            ),
        ],
      ),
      onTap: () => _open(context, entry, fee),
    );
  }

  void _open(BuildContext context, StudentEntry entry, StudentFee? fee) {
    if (widget.pickMode) {
      // A circular reaches a student through his payment code.
      if (entry.paymentNumber.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'This student has no payment code yet. Open his record first.',
            ),
          ),
        );
      } else {
        Navigator.of(context).pop(entry);
      }
      return;
    }
    if (fee != null) {
      context.push(
        widget.readOnly ? AppRoutes.principalFeeRecord : AppRoutes.bursarRecord,
        extra: fee.id,
      );
    } else if (!widget.readOnly) {
      // No fee record yet: open the form already filled with this student.
      context.push(AppRoutes.bursarAdd, extra: entry);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This student has no fee record yet.')),
      );
    }
  }
}

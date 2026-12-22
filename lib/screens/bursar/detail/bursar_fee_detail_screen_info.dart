part of 'bursar_fee_detail_screen.dart';

extension _FeeDetailInfo on _BursarFeeDetailScreenState {
  Widget _personalInfoButton() {
    return StreamBuilder(
      stream: _fee,
      builder: (context, snapshot) {
        final fee = snapshot.data;
        if (fee == null) return const SizedBox.shrink();
        final hasStudentNumber = fee.studentNumber.isNotEmpty;
        return IconButton(
          icon: const Icon(Icons.badge_outlined),
          tooltip: 'Personal info',
          onPressed: () => context.push(
            AppRoutes.registrarStudentBio,
            extra: (
              bioKey: hasStudentNumber
                  ? StudentNumber.bioKey(fee.studentNumber)
                  : fee.paymentNumber,
              label: hasStudentNumber
                  ? fee.studentNumber
                  : 'Payment code ${fee.paymentNumber}',
            ),
          ),
        );
      },
    );
  }

  List<Widget> _identity(BuildContext context, StudentFee fee) {
    return [
      Text(fee.name, style: Theme.of(context).textTheme.headlineSmall),
      Text(fee.studentNumber.isEmpty ? 'No admission number yet' : fee.studentNumber),
      Text('Payment code: ${fee.paymentNumber}'),
      if (fee.studentNumber.isEmpty && !widget.readOnly)
        TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (_) => StudentNumberDialog(
              repository: _repository,
              paymentNumber: fee.paymentNumber,
            ),
          ),
          child: const Text('Add admission number'),
        ),
      Text(kTrackDefinitions[fee.programType]?.label ??
          fee.programType.name),
      Text('Year ${fee.year} · Semester ${fee.semester}'),
    ];
  }

  List<Widget> _amounts(StudentFee fee) {
    return [
      _row('Tuition', formatUgx(fee.tuition)),
      if (fee.broughtForward > 0)
        _row('Brought forward', formatUgx(fee.broughtForward)),
      _row('Paid', formatUgx(fee.paid)),
      _row(
        fee.balance < 0 ? 'Credit' : 'Balance',
        formatUgx(fee.balance.abs()),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: FeeStatusLabel(fee.status),
      ),
    ];
  }
}

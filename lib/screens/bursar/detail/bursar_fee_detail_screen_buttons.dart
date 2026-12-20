part of 'bursar_fee_detail_screen.dart';

extension _FeeDetailButtons on _BursarFeeDetailScreenState {
  /// The one main action of the page.
  Widget _recordButton() => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: FilledButton.icon(
          onPressed: _recordPayment,
          icon: const Icon(Icons.add),
          label: const Text('Record payment'),
        ),
      );

  /// Everything else the Bursar can do to this semester's record.
  Widget _menu() => StreamBuilder<StudentFee?>(
        stream: _fee,
        builder: (context, snapshot) {
          final fee = snapshot.data;
          if (fee == null) return const SizedBox.shrink();
          return PopupMenuButton<String>(
            onSelected: (choice) => switch (choice) {
              'tuition' => _editTuition(fee),
              'next' => context.push(AppRoutes.bursarAdd, extra: fee),
              'contact' => editStudentContact(
                  context,
                  sharedKey: fee.studentNumber.isNotEmpty
                      ? StudentNumber.bioKey(fee.studentNumber)
                      : fee.paymentNumber,
                  name: fee.name,
                  office: Office.bursar,
                ),
              _ => _clearanceSlip(),
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                  value: 'tuition', child: Text('Change tuition')),
              const PopupMenuItem(
                  value: 'next', child: Text('Open next semester')),
              const PopupMenuItem(
                  value: 'contact', child: Text('Contact details')),
              if (fee.status == FeeStatus.cleared)
                const PopupMenuItem(
                    value: 'slip', child: Text('Save clearance slip (PDF)')),
            ],
          );
        },
      );
}

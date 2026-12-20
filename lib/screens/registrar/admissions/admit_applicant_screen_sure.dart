part of 'admit_applicant_screen.dart';

extension _AdmitApplicantScreenStateSure on _AdmitApplicantScreenState {
  Future<bool> _sure(String number) async {
    final unpaid = widget.record.paymentStatus != 'confirmed';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Admit this applicant?'),
        content: Text(
          '${widget.record.fullName} will be registered as $number.'
          '${unpaid ? '\n\nThe application fee is NOT confirmed.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(unpaid ? 'Admit anyway' : 'Admit'),
          ),
        ],
      ),
    );
    return ok == true;
  }
}

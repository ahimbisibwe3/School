part of 'student_account_section.dart';

/// The activation code (shown once) and the ways to send the admission-form
/// link: the phone's own SMS app with the student's number and the message
/// filled in (the Registrar taps Send), or on a PC a QR that opens the same
/// message on the Registrar's phone. The code is not in the message: it is on
/// the form behind the single-use link.
class _ActivationCodeDialog extends StatefulWidget {
  final String admissionNumber;
  final ActivationIssued issued;

  /// Set when the link goes with the interview result: the message then says
  /// the student passed, with this mark, and thanks them.
  final num? interviewScore;
  const _ActivationCodeDialog(
    this.admissionNumber,
    this.issued, {
    this.interviewScore,
  });

  @override
  State<_ActivationCodeDialog> createState() => _ActivationCodeDialogState();
}

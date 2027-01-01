part of 'application_dialogs.dart';

/// Reject with a reason the applicant can read.
class RejectApplicationDialog extends StatefulWidget {
  final StaffApplication application;
  final StaffApplicationRepository repository;

  const RejectApplicationDialog({
    super.key,
    required this.application,
    required this.repository,
  });

  @override
  State<RejectApplicationDialog> createState() =>
      _RejectApplicationDialogState();
}

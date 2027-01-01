part of 'edit_staff_dialog.dart';

/// Edit the name; email, position and role are fixed. The position is the
/// one the person chose when creating the account.
class EditStaffDialog extends StatefulWidget {
  final StaffRepository repository;
  final StaffAccount staff;

  const EditStaffDialog({super.key, 
    required this.repository,
    required this.staff,
  });

  @override
  State<EditStaffDialog> createState() => _EditStaffDialogState();
}

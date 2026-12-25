import 'package:material_ui/material_ui.dart';
import '../common/app_icon.dart';
import '../../data/models/office_alert.dart';
import '../../data/models/student_contact.dart';
import '../../data/repositories/student_contact_repository.dart';
import 'student_contact_dialog.dart';

/// The phone numbers and email the Registrar and the Bursar share for a
/// student. [office] is the viewer's own office, who may edit; null is view
/// only (the Principal).
class StudentContactCard extends StatefulWidget {
  final String sharedKey;
  final String name;
  final Office? office;

  const StudentContactCard({
    super.key,
    required this.sharedKey,
    required this.name,
    required this.office,
  });

  @override
  State<StudentContactCard> createState() => _StudentContactCardState();
}

class _StudentContactCardState extends State<StudentContactCard> {
  late final _contact =
      StudentContactRepository().watch(widget.sharedKey);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<StudentContact>(
      stream: _contact,
      builder: (context, snapshot) {
        final contact = snapshot.data ?? StudentContact.empty;
        String show(String v) => v.isEmpty ? 'Not recorded' : v;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Contact details',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                Text('Student phone: ${show(contact.phone)}'),
                Text('Student email: ${show(contact.email)}'),
                Text('Parent name: ${show(contact.guardianName)}'),
                Text('Parent phone: ${show(contact.guardianPhone)}'),
                if (widget.office != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => editStudentContact(
                        context,
                        sharedKey: widget.sharedKey,
                        name: widget.name,
                        office: widget.office!,
                      ),
                      icon: const AppIcon(AppIcons.pencil),
                      label: const Text('Edit'),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

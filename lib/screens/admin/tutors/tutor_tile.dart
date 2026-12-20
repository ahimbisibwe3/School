import 'package:material_ui/material_ui.dart';
import '../../../core/utils/staff_access.dart';
import '../../../data/models/tutor_account.dart';
import '../../../providers/tutor_provider.dart';
import '../../../widgets/device/issue_access_code.dart';
import 'assign_subject_dialog.dart';
import 'tutor_assignment_list.dart';
import '../../../core/errors/app_failure.dart';
import '../../../widgets/profile/profile_avatar.dart';

part 'tutor_tile_status_color.dart';
part 'tutor_tile_show_assign_dialog.dart';
part 'tutor_tile_details.dart';

class TutorTile extends StatelessWidget {
  final TutorAccount tutor;
  final TutorProvider tutorProvider;

  const TutorTile({super.key, required this.tutor, required this.tutorProvider});

  @override
  Widget build(BuildContext context) {
    final access = StaffAccess.of(context);
    return ExpansionTile(
      leading: ProfileAvatar(uid: tutor.id, name: tutor.name),
      title: Text(tutor.name),
      subtitle: Text(tutor.email),
      trailing: Chip(
        label: Text(
          tutor.status.name,
          style: const TextStyle(fontSize: 11, color: Colors.white),
        ),
        backgroundColor: _statusColor(),
        padding: EdgeInsets.zero,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ..._detailRows(context, access),
            ],
          ),
        ),
      ],
    );
  }
}

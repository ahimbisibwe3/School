import 'package:material_ui/material_ui.dart';
import '../../widgets/common/app_icon.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/staff_access.dart';
import '../../data/models/pending_action.dart';
import '../../data/models/staff_application.dart';
import '../../data/repositories/staff_application_repository.dart';
import '../../data/repositories/verification_repository.dart';

/// A reminder of requests waiting for a senior, shown only when there are
/// some. For the Principal and the Deputy the count also includes staff
/// applications waiting to be approved.
class ApprovalsHomeCard extends StatefulWidget {
  final StaffAccess access;
  final VoidCallback onTap;

  const ApprovalsHomeCard({
    super.key,
    required this.access,
    required this.onTap,
  });

  @override
  State<ApprovalsHomeCard> createState() => _ApprovalsHomeCardState();
}

class _ApprovalsHomeCardState extends State<ApprovalsHomeCard> {
  late final Stream<List<PendingAction>>? _waiting =
      widget.access.senior == null
          ? null
          : VerificationRepository().watchPending(widget.access.senior!);

  late final Stream<List<StaffApplication>>? _applications =
      widget.access.canManageStaff
          ? StaffApplicationRepository().watchWaiting()
          : null;

  @override
  Widget build(BuildContext context) {
    if (!widget.access.takesPartInApprovals) return const SizedBox.shrink();
    final both = widget.access.canManageStaff;
    return StreamBuilder<List<PendingAction>>(
      stream: _waiting,
      builder: (context, snapshot) {
        final requests = snapshot.data?.length ?? 0;
        return StreamBuilder<List<StaffApplication>>(
          stream: _applications,
          builder: (context, applications) {
            final count = requests + (applications.data?.length ?? 0);
            // A reminder only: with nothing waiting, the side drawer is the way in.
            if (count == 0) return const SizedBox.shrink();
            return Card(
              child: ListTile(
                leading: Badge(
                  label: Text('$count'),
                  child: const AppIcon(AppIcons.checkMarkButton, color: AppColors.primary),
                ),
                title: Text('$count waiting for your approval'),
                trailing: const Icon(Icons.chevron_right),
                onTap: widget.onTap,
              ),
            );
          },
        );
      },
    );
  }
}

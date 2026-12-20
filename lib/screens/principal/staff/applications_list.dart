import 'package:material_ui/material_ui.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/staff_application.dart';
import '../../../data/repositories/staff_application_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/staff/registration_switch_tile.dart';
import 'application_dialogs.dart';

part 'applications_list_snack.dart';

/// Staff who applied for themselves and wait for the Principal or Deputy.
/// Rules re-check every write. Shown as the "New staff" tab of Approvals.
class ApplicationsList extends StatefulWidget {
  const ApplicationsList({super.key});

  @override
  State<ApplicationsList> createState() => _ApplicationsListState();
}

class _ApplicationsListState extends State<ApplicationsList> {
  final _repository = StaffApplicationRepository();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<StaffApplication>>(
      stream: _repository.watchWaiting(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AppErrorDisplay(
            failure: UnknownFailure(snapshot.error.toString()),
          );
        }
        if (!snapshot.hasData) return const AppLoadingIndicator();
        final list = snapshot.data!;
        return ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            const RegistrationSwitchTile(),
            const Divider(height: 1),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('No applications waiting.')),
              ),
            for (final a in list) ...[
              _tile(a),
              const Divider(height: 1),
            ],
          ],
        );
      },
    );
  }
}

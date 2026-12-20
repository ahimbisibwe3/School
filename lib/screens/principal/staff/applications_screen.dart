import 'package:material_ui/material_ui.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/staff_application.dart';
import '../../../data/repositories/staff_application_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/staff/registration_switch_tile.dart';
import '../../../widgets/staff/section_drawers.dart';
import '../../../widgets/staff/staff_drawer.dart';
import 'application_dialogs.dart';

/// Staff who applied for themselves and wait for the Principal or Deputy.
/// Rules re-check every write.
class ApplicationsScreen extends StatefulWidget {
  const ApplicationsScreen({super.key});

  @override
  State<ApplicationsScreen> createState() => _ApplicationsScreenState();
}

class _ApplicationsScreenState extends State<ApplicationsScreen> {
  final _repository = StaffApplicationRepository();

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _approve(StaffApplication a) async {
    final done = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ApproveApplicationDialog(
        application: a,
        repository: _repository,
      ),
    );
    if (done == true) _snack('${a.name} approved as ${a.position}.');
  }

  Future<void> _reject(StaffApplication a) async {
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => RejectApplicationDialog(
        application: a,
        repository: _repository,
      ),
    );
    if (done == true) _snack('${a.name} was not approved.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: const Text('Applications'),
      ),
      drawer: appDrawer(context, current: 'applications'),
      body: StreamBuilder<List<StaffApplication>>(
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
      ),
    );
  }

  Widget _tile(StaffApplication a) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(a.name,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text('${a.position}${a.isOther ? ' (typed by applicant)' : ''}'),
          Text('${a.email}  |  ${a.phone}'),
          if (a.description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(a.description),
          ],
          const SizedBox(height: 6),
          if (!a.verified)
            const Text('Email not confirmed yet.',
                style: TextStyle(color: Colors.orange)),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: a.verified ? () => _approve(a) : null,
                  child: const Text('Approve'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                  ),
                  onPressed: () => _reject(a),
                  child: const Text('Reject'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

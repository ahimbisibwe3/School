import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/staff_access.dart';
import '../../data/models/pending_action.dart';
import '../../data/repositories/verification_repository.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';
import '../principal/staff/applications_list.dart';
import 'pending_action_card.dart';

/// Senior: approval queue. Assistant: own proposals. The Principal and the
/// Deputy also get a "New staff" tab: staff who registered themselves and wait
/// to be approved.
class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key});

  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> {
  final _repository = VerificationRepository();
  late final Senior? _senior = StaffAccess(
    context.read<AuthProvider>().resolvedRole,
  ).senior;
  late final Stream<List<PendingAction>> _actions = _senior == null
      ? _repository.watchMine()
      : _repository.watchPending(_senior);

  @override
  Widget build(BuildContext context) {
    final senior = _senior;
    final withApplications = StaffAccess.of(context).canManageStaff;
    final requests = _requests(senior);
    if (!withApplications) {
      return Scaffold(
        appBar: AppBar(
          title: Text(senior == null ? 'My requests' : 'Approvals'),
        ),
        body: requests,
      );
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Approvals'),
          bottom: const TabBar(
            tabs: [Tab(text: 'Requests'), Tab(text: 'New staff')],
          ),
        ),
        body: TabBarView(children: [requests, const ApplicationsList()]),
      ),
    );
  }

  Widget _requests(Senior? senior) => StreamBuilder<List<PendingAction>>(
        stream: _actions,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppErrorDisplay(
              failure: UnknownFailure(snapshot.error.toString()),
            );
          }
          final actions = snapshot.data;
          if (actions == null) return const AppLoadingIndicator();
          if (actions.isEmpty) {
            return AppEmptyState(
              icon: Icons.task_alt,
              title: 'Nothing here',
              message: senior == null
                  ? 'Changes that need approval will be listed here.'
                  : 'No requests are waiting for you.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final action in actions)
                PendingActionCard(
                  key: ValueKey(action.id),
                  action: action,
                  canDecide: senior != null,
                ),
            ],
          );
        },
      );
}

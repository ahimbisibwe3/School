import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/tutor_assignment.dart';
import '../../../data/repositories/structure_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/tutor_provider.dart';
import '../../../data/services/notification_service.dart';
import '../../notices/notice_push_open.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/common/notice_bell_button.dart';
import '../../../widgets/staff/notice_drawer_widgets.dart' show DrawerMenuButton;
import '../../../widgets/tutor/tutor_drawer.dart';
import '../../../widgets/common/next_up_card.dart';
import '../../../widgets/common/reminders_card.dart';
import 'assigned_subject_list.dart';
import '../../../widgets/device/device_access_flow.dart';

part 'tutor_dashboard_screen_register_notification_device.dart';

/// Tutor home. "Not assigned" shows inline from the live stream; the
/// tutorNotAssigned route is unused.
class TutorDashboardScreen extends StatefulWidget {
  const TutorDashboardScreen({super.key});

  @override
  State<TutorDashboardScreen> createState() => _TutorDashboardScreenState();
}

class _TutorDashboardScreenState extends State<TutorDashboardScreen> {
  final _tutorProvider = TutorProvider();
  final _structureRepository = StructureRepository();
  final _notificationService = NotificationService();
  StreamSubscription<RemoteMessage>? _foregroundMessages;
  StreamSubscription<RemoteMessage>? _openedMessages;

  @override
  void initState() {
    super.initState();
    DeviceAccessFlow.runOnce(context);
    unawaited(_registerNotificationDevice());
    _foregroundMessages =
        _notificationService.onForegroundMessage.listen(_showPushAlert);
    _openedMessages = _notificationService.onMessageOpenedApp.listen(
      _openNotices,
    );
    unawaited(_openInitialNotification());
  }

  @override
  void dispose() {
    _tutorProvider.dispose();
    unawaited(_foregroundMessages?.cancel());
    unawaited(_openedMessages?.cancel());
    unawaited(_notificationService.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final tutorId = auth.firebaseUser?.uid;
    final tutorName = auth.tutorAccount?.name ?? 'Tutor';

    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: Text('Hi, $tutorName'),
        actions: const [NoticeBellButton()],
      ),
      drawer: const TutorDrawer(current: TutorDrawerPage.subjects),
      body: _withReminders(tutorId == null
          ? const AppLoadingIndicator()
          : StreamBuilder<List<TutorAssignment>>(
              stream: _tutorProvider.watchOwnAssignments(tutorId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const AppLoadingIndicator();
                }
                if (snapshot.hasError) {
                  return AppErrorDisplay(
                    failure: UnknownFailure(snapshot.error.toString()),
                  );
                }

                final assignments = snapshot.data ?? [];
                if (assignments.isEmpty) {
                  // Empty state from the stream.
                  return const AppEmptyState(
                    icon: Icons.hourglass_empty,
                    title: 'Not yet assigned',
                    message:
                        'Ask the Registrar to assign you a subject. It will appear '
                        'here.',
                  );
                }

                return AssignedSubjectList(
                  assignments: assignments,
                  structureRepository: _structureRepository,
                );
              },
            )),
    );
  }

  /// Reminders above the subjects, scrolling on their own when there are many.
  Widget _withReminders(Widget child) => Column(
        children: [
          if (context.read<AuthProvider>().firebaseUser?.uid case final uid?)
            NextUpCard.tutor(uid, key: ValueKey('next $uid')),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220),
            child: const SingleChildScrollView(child: RemindersCard()),
          ),
          Expanded(child: child),
        ],
      );
}

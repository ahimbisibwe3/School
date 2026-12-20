import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_failure.dart';
import '../../data/services/notification_api.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';

part 'notification_compose_screen_request_id.dart';
part 'notification_compose_screen_form.dart';
part 'notification_compose_screen_fields.dart';

/// Sends an in-app notice and push alert to one active staff member or tutor.
class NotificationComposeScreen extends StatefulWidget {
  const NotificationComposeScreen({super.key});

  @override
  State<NotificationComposeScreen> createState() =>
      _NotificationComposeScreenState();
}

class _NotificationComposeScreenState extends State<NotificationComposeScreen> {
  final _api = NotificationApi();
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  late Future<List<NotificationRecipient>> _recipients = _loadRecipients();

  /// Everyone who can be told, except the sender.
  Future<List<NotificationRecipient>> _loadRecipients() async {
    final me = FirebaseAuth.instance.currentUser?.uid;
    final all = await _api.recipients();
    return [
      for (final r in all)
        if (r.uid != me) r,
    ];
  }
  NotificationRecipient? _recipient;
  bool _sensitive = false;
  bool _sending = false;
  AppFailure? _error;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New notification')),
      body: FutureBuilder<List<NotificationRecipient>>(
        future: _recipients,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppErrorDisplay(
              failure: UnknownFailure(snapshot.error.toString()),
              onRetry: () => setState(() {
                _recipients = _loadRecipients();
              }),
            );
          }
          final recipients = snapshot.data;
          if (recipients == null) return const AppLoadingIndicator();
          if (recipients.isEmpty) {
            return const AppEmptyState(
              icon: Icons.people_outline,
              title: 'No recipients available',
              message: 'There are no active staff members or tutors to notify.',
            );
          }
          return _form(recipients);
        },
      ),
    );
  }
}

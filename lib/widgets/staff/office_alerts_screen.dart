import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../core/errors/app_failure.dart';
import '../../data/models/office_alert.dart';
import '../../data/repositories/student_contact_repository.dart';
import '../common/app_empty_state.dart';
import '../common/app_error_display.dart';
import '../common/app_loading_indicator.dart';

/// What the other office changed in the details the two share. Opening an
/// item marks it seen.
class OfficeAlertsScreen extends StatefulWidget {
  /// The office reading, so it shows what the other office did.
  final Office viewer;

  const OfficeAlertsScreen({super.key, required this.viewer});

  @override
  State<OfficeAlertsScreen> createState() => _OfficeAlertsScreenState();
}

class _OfficeAlertsScreenState extends State<OfficeAlertsScreen> {
  final _repository = StudentContactRepository();
  late final _alerts = _repository.watchAlertsFor(widget.viewer);

  Future<void> _markSeen(OfficeAlert alert) async {
    if (alert.seen) return;
    try {
      await _repository.markSeen(alert.id);
    } on AppFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Changes by the ${widget.viewer.other.label}')),
      body: StreamBuilder<List<OfficeAlert>>(
        stream: _alerts,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppErrorDisplay(
              failure: UnknownFailure(snapshot.error.toString()),
            );
          }
          if (!snapshot.hasData) return const AppLoadingIndicator();
          final alerts = snapshot.data!;
          if (alerts.isEmpty) {
            return AppEmptyState(
              icon: Icons.notifications_none,
              title: 'Nothing yet',
              message: 'You will see here when the '
                  '${widget.viewer.other.label} changes a student\'s details.',
            );
          }
          final when = DateFormat('d MMM yyyy, HH:mm');
          return ListView.separated(
            itemCount: alerts.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final a = alerts[i];
              return ListTile(
                leading: Icon(
                  a.seen ? Icons.done : Icons.circle,
                  size: a.seen ? 24 : 12,
                ),
                title: Text(
                  a.summary,
                  style: TextStyle(
                    fontWeight: a.seen ? FontWeight.normal : FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  '${a.key.replaceAll('_', '/')} · ${a.byName} · '
                  '${when.format(a.at)}',
                ),
                onTap: () => _markSeen(a),
              );
            },
          );
        },
      ),
    );
  }
}

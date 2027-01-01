import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/fee_view.dart';
import '../../../data/services/circular_lookup_service.dart';
import '../../../data/services/fee_lookup_service.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import 'circular_screen.dart';
import 'fee_card.dart';

part 'student_fees_screen_show.dart';

/// Fees: the signed-in student's (or their guardian's read-only view). No
/// payment code is asked for: the account is the proof. Nothing is saved.
class StudentFeesScreen extends StatefulWidget {
  const StudentFeesScreen({super.key});

  @override
  State<StudentFeesScreen> createState() => _StudentFeesScreenState();
}

class _StudentFeesScreenState extends State<StudentFeesScreen> {
  final _service = FeeLookupService();
  final _circulars = CircularLookupService();
  List<FeeView>? _fees;
  AppFailure? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _show();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My fees')),
      drawer: _drawer(context),
      body: _body(),
    );
  }

  Widget _body() {
    final fees = _fees;
    if (_error != null && fees == null) {
      return AppErrorDisplay(failure: _error!, onRetry: _busy ? null : _show);
    }
    if (fees == null) return const AppLoadingIndicator();
    if (fees.isEmpty) {
      return const AppEmptyState(
        icon: Icons.payments_outlined,
        title: 'No fees yet',
        message: 'Your fees appear here when the Bursar records them.',
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [for (final view in fees) FeeCard(view)],
    );
  }

  Widget _drawer(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: ListView(
          children: [
            ListTile(
              leading: const Icon(Icons.refresh),
              title: const Text('Refresh fees'),
              enabled: !_busy,
              onTap: () {
                Navigator.of(context).pop();
                _show();
              },
            ),
            ListTile(
              leading: const AppIcon(AppIcons.pageFacingUp),
              title: const Text('Semester circular'),
              enabled: !_busy,
              onTap: () {
                Navigator.of(context).pop();
                _showCircular();
              },
            ),
          ],
        ),
      ),
    );
  }
}

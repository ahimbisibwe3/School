import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/fee_export.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/save_file.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../core/errors/app_failure.dart';
import '../../../widgets/staff/section_drawers.dart';
import '../../../widgets/staff/staff_drawer.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../fee_status_label.dart';

part 'bursar_dashboard_screen_list.dart';
part 'bursar_dashboard_screen_parts.dart';

/// Fee list with search, filter and totals; [readOnly] for the Principal.
class BursarDashboardScreen extends StatefulWidget {
  final bool readOnly;

  const BursarDashboardScreen({super.key, this.readOnly = false});

  @override
  State<BursarDashboardScreen> createState() => _BursarDashboardScreenState();
}

class _BursarDashboardScreenState extends State<BursarDashboardScreen> {
  final _records = FeeRepository().watchAll();
  String _search = '';
  FeeStatus? _filter; // null = all

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: const Text('Student fees'),
      ),
      drawer: feesDrawer(context, readOnly: widget.readOnly),
      floatingActionButton: widget.readOnly ? null : FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.bursarAdd),
        icon: const Icon(Icons.note_add),
        label: const Text('Open student record'),
      ),
      body: StreamBuilder<List<StudentFee>>(
        stream: _records,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppErrorDisplay(
              failure: UnknownFailure(snapshot.error.toString()),
            );
          }
          if (!snapshot.hasData) return const AppLoadingIndicator();

          final all = snapshot.data!;
          if (all.isEmpty) {
            return AppEmptyState(
              icon: Icons.payments,
              title: 'No fee records yet',
              message: widget.readOnly
                  ? 'The Bursar has not added any.'
                  : 'Tap "Open student record" to open the first one.',
            );
          }
          return _feeList(context, all);
        },
      ),
    );
  }
}

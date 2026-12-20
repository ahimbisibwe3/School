import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/constants/user_role.dart';
import '../../../providers/auth_provider.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/fee_export.dart';
import '../../../core/utils/fee_totals.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/save_file.dart';
import '../../../core/utils/student_number.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../data/models/office_alert.dart';
import '../../../widgets/staff/student_contact_dialog.dart';
import '../fee_status_label.dart';
import 'payment_dialog.dart';
import 'tuition_dialog.dart';
import 'student_number_dialog.dart';
import '../../../data/models/staff_account.dart';

part 'bursar_fee_detail_actions.dart';
part 'bursar_fee_detail_screen_row.dart';
part 'bursar_fee_detail_screen_info.dart';
part 'bursar_fee_detail_screen_buttons.dart';
part 'bursar_fee_detail_screen_tuition.dart';
part 'bursar_fee_detail_screen_semesters.dart';

/// One semester's fees and payments.
class BursarFeeDetailScreen extends StatefulWidget {
  final String feeId;
  /// The Principal sees the record but changes nothing.
  final bool readOnly;

  const BursarFeeDetailScreen({
    super.key,
    required this.feeId,
    this.readOnly = false,
  });

  @override
  State<BursarFeeDetailScreen> createState() => _BursarFeeDetailScreenState();
}

class _BursarFeeDetailScreenState extends State<BursarFeeDetailScreen> {
  final _repository = FeeRepository();
  /// The semester on show; the others are one tap away.
  late String _feeId = widget.feeId;
  late Stream<StudentFee?> _fee = _repository.watch(_feeId).asBroadcastStream();
  late Stream<List<FeePayment>> _payments = _repository.watchPayments(_feeId);
  late Stream<List<TuitionChange>> _tuitionChanges =
      _repository.watchTuitionChanges(_feeId);
  late final Stream<List<StudentFee>> _semesters = _repository
      .watchForNumber(widget.feeId.substring(0, widget.feeId.indexOf('_')))
      .asBroadcastStream();

  void _select(String id) => setState(() {
        _feeId = id;
        _fee = _repository.watch(id).asBroadcastStream();
        _payments = _repository.watchPayments(id);
        _tuitionChanges = _repository.watchTuitionChanges(id);
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student fees'),
        actions: [
          // The Bursar side sees a student's personal info (view only).
          _personalInfoButton(),
          if (!widget.readOnly) _menu(),
        ],
      ),
      body: StreamBuilder<StudentFee?>(
        stream: _fee,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppErrorDisplay(
              failure: UnknownFailure(snapshot.error.toString()),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AppLoadingIndicator();
          }
          final fee = snapshot.data;
          if (fee == null) {
            return const AppEmptyState(
              icon: Icons.payments,
              title: 'Record not found',
              message: 'Go back and choose a student.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              ..._identity(context, fee),
              _semesterPicker(),
              const SizedBox(height: 16),
              ..._amounts(fee),
              if (!widget.readOnly) _recordButton(),
              const Divider(height: 32),
              Text('Payments', style: Theme.of(context).textTheme.titleMedium),
              _history(),
              _tuitionHistory(),
            ],
          );
        },
      ),
    );
  }
}

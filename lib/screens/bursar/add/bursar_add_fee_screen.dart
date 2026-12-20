import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/fee_totals.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/student_number.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../data/repositories/student_number_repository.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/forms/academic_structure_picker.dart';
import '../../../widgets/forms/app_text_field.dart';

part 'bursar_add_fee_actions.dart';
part 'bursar_add_fee_actions_save.dart';
part 'bursar_add_fee_fields.dart';

/// New tuition record; "Find student" fills by student number. Never writes `students`.
class BursarAddFeeScreen extends StatefulWidget {
  /// Set when adding another semester for a student already listed.
  final StudentFee? from;

  const BursarAddFeeScreen({super.key, this.from});

  @override
  State<BursarAddFeeScreen> createState() => _BursarAddFeeScreenState();
}

class _BursarAddFeeScreenState extends State<BursarAddFeeScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _studentNumber = TextEditingController(text: widget.from?.studentNumber);
  late final _name = TextEditingController(text: widget.from?.name);
  late final _number =
      TextEditingController(text: widget.from?.paymentNumber);
  final _tuition = TextEditingController();
  final _brought = TextEditingController();

  ProgramType? _track;
  int? _year;
  int? _semester;
  int _pickerVersion = 0; // rebuilds the picker after a lookup
  String? _lookupNote;

  /// The student's records already on file; null until looked up.
  List<StudentFee>? _records;
  bool get _known => _records?.isNotEmpty ?? false;

  /// The tuition last filled in from the class, so a typed one is kept.
  String _filled = '';
  AppFailure? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final from = widget.from;
    _track = from?.programType;
    if (from != null) {
      final next = _after(from);
      _year = next?.$1;
      _semester = next?.$2;
      if (from.studentNumber.isNotEmpty) {
        _find();
      } else {
        _fillTuition();
        _loadBalance();
      }
    }
  }

  /// The semester after [fee]'s on its programme, or null after the last.
  static (int, int)? _after(StudentFee fee) {
    final years = kTrackDefinitions[fee.programType]?.semestersPerYear;
    if (years == null) return null;
    if (fee.semester < (years[fee.year] ?? 0)) {
      return (fee.year, fee.semester + 1);
    }
    return years.containsKey(fee.year + 1) ? (fee.year + 1, 1) : null;
  }

  @override
  void dispose() {
    _studentNumber.dispose();
    _name.dispose();
    _number.dispose();
    _tuition.dispose();
    _brought.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Open student record')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _formFields(),
          ),
        ),
      ),
    );
  }
}

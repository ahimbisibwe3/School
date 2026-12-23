import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/fee_totals.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/student_listing.dart';
import '../../../core/utils/admission_number.dart';
import '../../../data/models/student_entry.dart';
import '../../../data/models/student_contact.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/models/student_record.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../data/repositories/bursar_profile_repository.dart';
import '../../../data/repositories/student_bio_repository.dart';
import '../../../data/repositories/student_contact_repository.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/forms/academic_structure_picker.dart';
import '../../../widgets/forms/app_text_field.dart';

part 'bursar_add_fee_actions.dart';
part 'bursar_add_fee_actions_save.dart';
part 'bursar_add_fee_fields.dart';
part 'bursar_add_fee_profile.dart';

/// New tuition record; "Find student" fills by admission number. Never writes `students`.
class BursarAddFeeScreen extends StatefulWidget {
  /// Set when adding another semester for a student already listed.
  final StudentFee? from;

  /// Set when a student without a fee record is tapped in the list: the form
  /// opens already filled with who they are.
  final StudentEntry? entry;

  const BursarAddFeeScreen({super.key, this.from, this.entry});

  @override
  State<BursarAddFeeScreen> createState() => _BursarAddFeeScreenState();
}

class _BursarAddFeeScreenState extends State<BursarAddFeeScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _admissionNumber = TextEditingController(
      text: widget.from?.admissionNumber ?? widget.entry?.admissionNumber);
  late final _name =
      TextEditingController(text: widget.from?.name ?? widget.entry?.name);
  late final _number = TextEditingController(
      text: widget.from?.paymentNumber ?? widget.entry?.paymentNumber);
  final _tuition = TextEditingController();
  final _brought = TextEditingController();

  /// Leaving the admission number box looks the student up, so the name, class
  /// and payment code fill in without a button.
  final _numberFocus = FocusNode();
  String _lookedUp = '';

  ProgramType? _track;
  int? _year;
  int? _semester;
  int _pickerVersion = 0; // rebuilds the picker after a lookup
  String? _lookupNote;

  /// The Registrar's admission record, bio data and contacts, read-only here.
  StudentRecord? _student;
  Map<String, String>? _bio;
  StudentContact? _contact;
  String? _profileNote;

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
    _numberFocus.addListener(() {
      if (!_numberFocus.hasFocus) _lookUpTyped();
    });
    final from = widget.from;
    final entry = widget.entry;
    _track = from?.programType ?? entry?.programType;
    if (from == null && entry != null) {
      _year = entry.year;
      _semester = entry.semester;
      _student = entry.student;
      _contact = entry.contact;
      // Fills the rest (payment code, class, tuition, balance) from the
      // student's records, so nothing has to be typed.
      if (entry.admissionNumber.isNotEmpty) {
        _find();
      } else {
        _fillTuition();
        if (entry.paymentNumber.isNotEmpty) _loadBalance();
      }
    }
    if (from != null) {
      final next = _after(from);
      _year = next?.$1;
      _semester = next?.$2;
      if (from.admissionNumber.isNotEmpty) {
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
    _admissionNumber.dispose();
    _name.dispose();
    _number.dispose();
    _tuition.dispose();
    _brought.dispose();
    _numberFocus.dispose();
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

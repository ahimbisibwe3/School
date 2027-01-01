import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/student_record.dart';
import '../../../data/models/subject.dart';
import '../../../data/models/uhpab.dart';
import '../../../data/models/uhpab_attempt.dart';
import '../../../data/models/uhpab_registration.dart';
import '../../../data/repositories/semester_calendar_repository.dart';
import '../../../data/repositories/structure_repository.dart';
import '../../../data/repositories/uhpab_attempt_repository.dart';
import '../../../data/repositories/uhpab_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import 'paper_history_card.dart';
import 'registration_card.dart';
import 'sitting_dialog.dart';

part 'uhpab_sittings_actions.dart';
part 'uhpab_sittings_actions_correct.dart';
part 'uhpab_sittings_screen_number.dart';
part 'uhpab_sittings_screen_body.dart';

/// A student's UHPAB sittings: which papers UHPAB registered, what each
/// sitting gave (pass, fail or missed), and what is carried as a retake. The
/// Registrar edits; assistants and the Principal view. UHPAB only.
class UhpabSittingsScreen extends StatefulWidget {
  final StudentRecord student;
  const UhpabSittingsScreen({super.key, required this.student});

  @override
  State<UhpabSittingsScreen> createState() => _UhpabSittingsScreenState();
}

class _UhpabSittingsScreenState extends State<UhpabSittingsScreen> {
  final _repository = UhpabAttemptRepository();
  final _subscriptions = <StreamSubscription<Object?>>[];
  late final bool _canEdit = context.read<AuthProvider>().hasRegistrarDuty;

  /// The Registrar, or an assistant: they type results, which stay unpublished
  /// (the rules allow an assistant only while Auto-verify is on for them).
  late final bool _canType = context.read<AuthProvider>().hasRegistrarDuty;

  List<UhpabAttempt>? _stored;
  List<UhpabUnit>? _units;
  List<Subject>? _subjects;
  bool _registrationLoaded = false;
  List<UhpabRegistration> _registrations = const [];
  bool _calendarLoaded = false;

  /// This semester's start date in the calendar; it names the registration.
  String? _semesterKey;
  bool _failed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    void failed(Object _) {
      if (mounted) setState(() => _failed = true);
    }

    _subscriptions.addAll([
      _repository.watchStored(_person).listen(
            (v) => setState(() => _stored = v),
            onError: failed,
          ),
      UhpabRepository().watch(_number).listen(
            (v) => setState(() => _units = v.units),
            onError: failed,
          ),
      _repository.watchRegistrations(_number).listen(
            (v) => setState(() {
              _registrations = v;
              _registrationLoaded = true;
            }),
            onError: failed,
          ),
      SemesterCalendarRepository().watch().listen(
            (v) => setState(() {
              _semesterKey = v.startsOn;
              _calendarLoaded = true;
            }),
            onError: failed,
          ),
      StructureRepository()
          .watchSubjectsForTrack(widget.student.programType)
          .listen((v) => setState(() => _subjects = v), onError: failed),
    ]);
  }

  @override
  void dispose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stored = _stored;
    final units = _units;
    final subjects = _subjects;
    return Scaffold(
      appBar: AppBar(title: const Text('UHPAB sittings')),
      body: _failed
          ? const AppErrorDisplay(
              failure: CourseworkFailure(
                'Could not load the sittings. Check your connection and '
                'permissions.',
              ),
            )
          : stored == null ||
                  units == null ||
                  subjects == null ||
                  !_calendarLoaded ||
                  !_registrationLoaded
              ? const AppLoadingIndicator()
              : _body(AttemptsLedger.merge(stored: stored, units: units),
                  subjects),
    );
  }
}

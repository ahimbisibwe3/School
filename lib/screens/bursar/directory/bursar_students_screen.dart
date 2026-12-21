import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/fee_export.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/save_file.dart';
import '../../../core/utils/student_listing.dart';
import '../../../core/utils/student_search.dart';
import '../../../data/models/student_entry.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/models/student_status.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../data/repositories/student_directory_repository.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/staff/section_drawers.dart';
import '../../../widgets/staff/staff_drawer.dart';
import '../../../widgets/staff/student_search_bar.dart';
import '../fee_status_label.dart';
import 'last_view.dart';

part 'bursar_students_sets.dart';
part 'bursar_students_set_view.dart';
part 'bursar_students_controls.dart';
part 'bursar_students_tile.dart';

/// Opens on the list of sets; a set opens to its classes and students. One
/// search box finds a student in any set. [readOnly] is the Principal's view.
/// With [pickMode] it is a picker: tapping a student closes the screen and
/// returns that [StudentEntry].
class BursarStudentsScreen extends StatefulWidget {
  final bool readOnly;
  final bool pickMode;

  const BursarStudentsScreen({
    super.key,
    this.readOnly = false,
    this.pickMode = false,
  });

  @override
  State<BursarStudentsScreen> createState() => _BursarStudentsScreenState();
}

class _BursarStudentsScreenState extends State<BursarStudentsScreen> {
  late final _entries = StudentDirectoryRepository().watch(
    widget.readOnly ? DirectoryViewer.principal : DirectoryViewer.bursar,
  );

  SetKey? _set;
  ProgramType? _class;
  String _query = '';
  StudentSort _sort = StudentSort.name;
  bool _descending = false;
  FeeStatus? _status;
  BalanceRange _range = BalanceRange.any;

  /// Null: each student's current semester.
  ({int year, int semester})? _semester;

  LastView? _pending;
  bool _reconciled = false;

  FeePicker get _pick => _semester == null
      ? currentFeeOf
      : feeOfSemester(_semester!.year, _semester!.semester);

  @override
  void initState() {
    super.initState();
    LastView.load(widget.readOnly).then((last) {
      if (mounted) setState(() => _pending = last);
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _set == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backToSets();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: _set == null
              ? (widget.pickMode ? const BackButton() : const DrawerMenuButton())
              : IconButton(
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'All sets',
                  onPressed: _backToSets,
                ),
          title: Text(
            _set == null
                ? (widget.pickMode ? 'Choose a student' : 'Student fees')
                : _set!.label,
          ),
        ),
        drawer:
            widget.pickMode ? null : feesDrawer(context, readOnly: widget.readOnly),
        body: StreamBuilder<List<StudentEntry>>(
          stream: _entries,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return AppErrorDisplay(
                failure: UnknownFailure(snapshot.error.toString()),
              );
            }
            if (!snapshot.hasData) return const AppLoadingIndicator();
            final all = snapshot.data!;
            _applyLastView(all);
            _repairStatusSummaries(all);
            if (all.isEmpty) {
              return const AppEmptyState(
                icon: Icons.groups,
                title: 'No students yet',
                message: 'Students appear here once the Registrar admits them.',
              );
            }
            return Column(
              children: [
                StudentSearchBar(
                  initialQuery: _query,
                  onChanged: (q) => setState(() => _query = q),
                ),
                Expanded(child: _body(context, all)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _body(BuildContext context, List<StudentEntry> all) {
    if (_query.trim().isNotEmpty) {
      return _studentList(context, StudentSearch.filter(all, _query));
    }
    final group = _set == null ? null : _groupFor(all, _set!);
    if (group == null) return _setList(context, all);
    return _setView(context, group);
  }

  SetGroup? _groupFor(List<StudentEntry> all, SetKey key) {
    for (final g in StudentListing.groupBySets(all)) {
      if (g.key == key) return g;
    }
    return null;
  }

  /// Once, after the saved set and class are read and the data is here.
  void _applyLastView(List<StudentEntry> all) {
    final last = _pending;
    if (last == null) return;
    _pending = null;
    final key = last.set;
    if (key != null && _groupFor(all, key) != null) {
      _set = key;
      _class = last.classType;
    }
  }

  /// The Registrar's badge reads a summary the Bursar's app keeps; fix any
  /// that is missing or out of date, once per visit.
  void _repairStatusSummaries(List<StudentEntry> all) {
    if (widget.readOnly || _reconciled) return;
    _reconciled = true;
    final fees = [for (final e in all) ...e.fees];
    FeeRepository().reconcileStatuses(fees);
  }

  void _openSet(SetKey key, [ProgramType? classType]) {
    setState(() {
      _set = key;
      _class = classType;
      _status = null;
      _range = BalanceRange.any;
      _semester = null;
    });
    LastView.save(widget.readOnly, _set, _class);
  }

  void _backToSets() {
    setState(() {
      _set = null;
      _class = null;
    });
    LastView.save(widget.readOnly, null, null);
  }

  void _pickClass(ProgramType? type) {
    setState(() => _class = type);
    LastView.save(widget.readOnly, _set, _class);
  }
}

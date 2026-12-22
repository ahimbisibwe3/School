import 'package:material_ui/material_ui.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/utils/last_class.dart';
import '../../../data/models/circular_semester_dates.dart';
import '../../../data/models/timetable.dart';
import '../../../data/repositories/semester_calendar_repository.dart';

part 'timetable_details_dialog_submit.dart';
part 'timetable_details_dialog_text_fields.dart';
part 'timetable_details_dialog_choices.dart';

/// Title and audience details.
class DetailsDialog extends StatefulWidget {
  final Timetable timetable;

  const DetailsDialog({super.key, required this.timetable});

  @override
  State<DetailsDialog> createState() => _DetailsDialogState();
}

class _DetailsDialogState extends State<DetailsDialog> {
  late final TextEditingController _title;
  late final TextEditingController _subtitle;
  late final TextEditingController _year;
  late TimetableType _type;
  late TimetableAudience _audience;
  late String _programType;
  late int _yearNo;
  late int _semester;
  String? _titleError;

  @override
  void initState() {
    super.initState();
    final t = widget.timetable;
    _title = TextEditingController(text: t.title);
    _subtitle = TextEditingController(text: t.subtitle);
    _year = TextEditingController(text: t.academicYear);
    _type = t.type;
    _audience = t.audience;
    _programType = t.programType;
    _yearNo = t.year;
    _semester = t.semester;
    if (_year.text.trim().isEmpty) _suggestAcademicYear();
    if (t.id.isEmpty && t.programType.isEmpty) _restoreLast();
  }

  /// A new timetable starts at the programme, year and semester of the last
  /// one saved here. The Registrar may change them.
  Future<void> _restoreLast() async {
    final last = await LastClass.read('timetable');
    if (last == null || !mounted || _programType.isNotEmpty) return;
    setState(() {
      _programType = last.track.name;
      _yearNo = last.year;
      _semester = last.semester;
    });
  }

  /// A timetable with no academic year yet gets the one the Registrar's
  /// calendar is in. The Registrar may retype it.
  Future<void> _suggestAcademicYear() async {
    try {
      final calendar = await SemesterCalendarRepository()
          .watch()
          .first
          .timeout(const Duration(seconds: 4));
      final dates = circularSemesterDates(calendar, DateTime.now());
      if (dates != null && mounted && _year.text.trim().isEmpty) {
        _year.text = academicYearFor(dates.start);
      }
    } catch (_) {
      // No calendar yet: it is typed by hand.
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _subtitle.dispose();
    _year.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Timetable details'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ..._textFields(),
              ..._choices(),
              const SizedBox(height: 12),
              const Text(
                'Choose a program to pick subjects by year and semester.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _submit, child: const Text('Done')),
      ],
    );
  }
}

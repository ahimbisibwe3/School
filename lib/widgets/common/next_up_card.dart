import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/next_lesson.dart';
import '../../data/models/semester_calendar.dart';
import '../../data/models/student_record.dart';
import '../../data/models/timetable.dart';
import '../../data/repositories/semester_calendar_repository.dart';
import '../../data/repositories/timetable_repository.dart';
import '../../data/repositories/tutor_repository.dart';

part 'next_up_load.dart';

/// The welcome screen's next lesson, from the published class timetables: a
/// student's own class, or the subjects a tutor is assigned to. Nothing at all
/// when there is none.
class NextUpCard extends StatefulWidget {
  final StudentRecord? student;
  final String? tutorId;

  const NextUpCard.student(StudentRecord this.student, {super.key})
      : tutorId = null;

  const NextUpCard.tutor(String this.tutorId, {super.key}) : student = null;

  @override
  State<NextUpCard> createState() => _NextUpCardState();
}

class _NextUpCardState extends State<NextUpCard> {
  List<Lesson> _lessons = const [];
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final lessons = await _lessonsFor(widget.student, widget.tutorId);
      if (!mounted || lessons.isEmpty) return;
      setState(() => _lessons = lessons);
      // Moves on to the following lesson while the screen stays open.
      _tick = Timer.periodic(const Duration(minutes: 1), (_) {
        if (mounted) setState(() {});
      });
    } catch (_) {
      // Offline or nothing readable: no card.
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final next = nextLesson(_lessons, now);
    if (next == null) return const SizedBox.shrink();
    final lesson = next.lesson;
    final today = DateUtils.isSameDay(next.day, now);
    final started = today && lesson.start <= now.hour * 60 + now.minute;
    final from = next.day.add(Duration(minutes: lesson.start));
    final when = [
      if (!today) DateFormat('EEEE').format(next.day),
      DateFormat('HH:mm').format(from),
      if (widget.tutorId != null) lesson.className,
    ].join(' · ');
    return Card(
      child: ListTile(
        leading: const Icon(Icons.event_note),
        title: Text('${started ? 'Now' : 'Next'}: ${lesson.name}'),
        subtitle: Text(when),
      ),
    );
  }
}

import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/lesson_alarm_plan.dart';
import '../../core/utils/next_lesson.dart';
import '../../data/models/calendar_event.dart';
import '../../data/models/student_record.dart';
import '../../data/services/lesson_source.dart';
import '../../data/services/reminder_refresh.dart';
import '../../data/services/reminder_sync.dart';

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
  List<CalendarEvent> _events = const [];
  Timer? _tick;
  StreamSubscription<RemoteMessage>? _changes;

  bool get _isStudent => widget.student != null;

  @override
  void initState() {
    super.initState();
    _load();
    ReminderSync.refresh.addListener(_plan);
    // A timetable changed while the app is open.
    try {
      _changes = FirebaseMessaging.onMessage.listen((m) {
        if (m.data['refresh'] == 'timetable') _load();
      });
    } catch (_) {}
  }

  Future<void> _load() async {
    try {
      final student = widget.student;
      final owner = student == null
          ? LessonOwner.tutor(widget.tutorId!)
          : LessonOwner.student(
              programme: student.programType.name,
              year: student.year,
              semester: student.semester,
            );
      await ReminderRefresh.remember(owner);
      final lessons = await lessonsFor(owner);
      final events = await ReminderSync.events();
      if (!mounted) return;
      _lessons = lessons;
      _events = events;
      unawaited(_plan());
      setState(() {});
      if (lessons.isEmpty) return;
      // Moves on to the following lesson while the screen stays open.
      _tick ??= Timer.periodic(const Duration(minutes: 1), (_) {
        if (mounted) setState(() {});
      });
    } catch (_) {
      // Offline or nothing readable: no card, and the alarms stay as they were.
    }
  }

  /// Sets this phone's alarms from what was just read.
  Future<void> _plan() => ReminderSync.apply(
        lessons: _lessons,
        events: _events,
        student: _isStudent,
      );

  @override
  void dispose() {
    ReminderSync.refresh.removeListener(_plan);
    _tick?.cancel();
    _changes?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final next = nextLesson(
      _lessons,
      now,
      skipDay: (day) => isHoliday(_events, day, student: _isStudent),
    );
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

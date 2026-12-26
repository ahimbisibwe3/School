import 'semester_calendar.dart';

/// Where a student is placed for clinical practice, typed by the Registrar.
class Placement {
  final String id;
  final String hospital;

  /// What the student is to do there.
  final String activities;

  /// What the student is to gain there.
  final String experience;

  /// YYYY-MM-DD.
  final String startDate;
  final String endDate;

  const Placement({
    required this.id,
    required this.hospital,
    required this.activities,
    required this.experience,
    required this.startDate,
    required this.endDate,
  });

  static const int maxHospital = 100;
  static const int maxText = 2000;

  /// Null if the placement does not end before it starts.
  static String? dateError(String start, String end) =>
      start.isNotEmpty && end.isNotEmpty && end.compareTo(start) < 0
          ? 'The end date is before the start date'
          : null;

  factory Placement.fromMap(String id, Map data) => Placement(
        id: id,
        hospital: data['hospital'] as String,
        activities: data['activities'] as String? ?? '',
        experience: data['experience'] as String? ?? '',
        startDate: data['startDate'] as String,
        endDate: data['endDate'] as String,
      );

  Map<String, Object> toMap() => {
        'hospital': hospital,
        'activities': activities,
        'experience': experience,
        'startDate': startDate,
        'endDate': endDate,
      };

  /// `Upcoming`, `Current` or `Completed` on the day [today].
  String stage(DateTime today) {
    final day = today.toIso8601String().substring(0, 10);
    if (day.compareTo(startDate) < 0) return 'Upcoming';
    return day.compareTo(endDate) > 0 ? 'Completed' : 'Current';
  }

  /// The semesters a placement may be in: this one and the next, when the
  /// Registrar has set their dates.
  static List<PlacementWindow> windowsOf(SemesterCalendar calendar) {
    final windows = <PlacementWindow>[];
    void add(String name, String? start, String? end) {
      if (start != null && end != null && _real(start) && _real(end) && end.compareTo(start) > 0) {
        windows.add(PlacementWindow(name, start, end));
      }
    }

    add('this semester', calendar.startsOn, calendar.endsOn);
    add('the next semester', calendar.nextStartsOn, calendar.nextEndsOn);
    return windows;
  }

  /// Null when [start] to [end] lies wholly inside one semester, else what is
  /// wrong. The Worker makes the same check, with the same words.
  static String? windowProblem(String start, String end, SemesterCalendar calendar) {
    final windows = windowsOf(calendar);
    if (windows.isEmpty) {
      return 'Set the semester dates first (Registrar, Semester calendar).';
    }
    if (windows.any((w) => start.compareTo(w.start) >= 0 && end.compareTo(w.end) <= 0)) {
      return null;
    }
    final starting = windows
        .where((w) => start.compareTo(w.start) >= 0 && start.compareTo(w.end) <= 0)
        .firstOrNull;
    if (starting != null) {
      return 'The placement ends after ${starting.name} (ends ${starting.end}).';
    }
    if (start.compareTo(windows.first.start) < 0) {
      return 'The placement starts before the semester (starts ${windows.first.start}).';
    }
    final last = windows.last;
    if (start.compareTo(last.end) > 0) {
      return 'The placement starts after ${last.name} ends (${last.end}).';
    }
    return 'The placement falls between two semesters. Placements cannot run through the break.';
  }

  /// Null when [placement] does not overlap any of [others] (a placement
  /// with its own id is not counted), else the one it collides with.
  static String? overlapProblem(Placement placement, Iterable<Placement> others) {
    for (final o in others) {
      if (o.id == placement.id) continue;
      if (placement.startDate.compareTo(o.endDate) <= 0 &&
          o.startDate.compareTo(placement.endDate) <= 0) {
        return 'It overlaps the placement at ${o.hospital} '
            '(${o.startDate} to ${o.endDate}).';
      }
    }
    return null;
  }

  static bool _real(String v) {
    final d = DateTime.tryParse(v);
    return d != null &&
        RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v) &&
        d.toIso8601String().substring(0, 10) == v;
  }

  /// Latest first.
  static List<Placement> sorted(List<Placement> placements) =>
      [...placements]..sort((a, b) {
          final byDate = b.startDate.compareTo(a.startDate);
          return byDate != 0 ? byDate : b.id.compareTo(a.id);
        });
}

/// One semester's dates, as a placement may use them.
class PlacementWindow {
  final String name;
  final String start;
  final String end;
  const PlacementWindow(this.name, this.start, this.end);
}

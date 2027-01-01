part of 'placement.dart';

List<PlacementWindow> _placementWindowsOf(SemesterCalendar calendar) {
  final windows = <PlacementWindow>[];
  void add(String name, String? start, String? end) {
    if (start != null && end != null && _placementReal(start) && _placementReal(end) && end.compareTo(start) > 0) {
      windows.add(PlacementWindow(name, start, end));
    }
  }

  add('this semester', calendar.startsOn, calendar.endsOn);
  add('the next semester', calendar.nextStartsOn, calendar.nextEndsOn);
  return windows;
}

String? _placementWindowProblem(String start, String end, SemesterCalendar calendar) {
  final windows = _placementWindowsOf(calendar);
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

String? _placementOverlapProblem(Placement placement, Iterable<Placement> others) {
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

bool _placementReal(String v) {
  final d = DateTime.tryParse(v);
  return d != null &&
      RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v) &&
      d.toIso8601String().substring(0, 10) == v;
}

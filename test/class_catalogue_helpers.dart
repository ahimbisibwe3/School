// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/utils/class_catalogue.dart';
import 'package:school_app/data/models/tutor_assignment.dart';

ClassStudent hS(ProgramType t, num? set, {int y = 1, int s = 1}) =>
    (programType: t, setNumber: set, year: y, semester: s);

TutorAssignment hA(String tutor, [List<String> topics = const []]) =>
    TutorAssignment(
      id: '${tutor}_x',
      tutorId: tutor,
      subjectId: 'x',
      assignedAt: DateTime(2026),
      topics: topics,
    );

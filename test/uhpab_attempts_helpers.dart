// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/uhpab.dart';
import 'package:school_app/data/models/uhpab_attempt.dart';
import 'package:school_app/data/models/uhpab_registration.dart';

UhpabUnit unit(String id, double mark, {int y = 1, int s = 1}) => UhpabUnit(
      subjectId: id,
      subjectName: id.toUpperCase(),
      year: y,
      semester: s,
      mark: mark,
    );

UhpabAttempt hSat(
  String id,
  int sitting,
  int attempt,
  double mark, {
  int y = 1,
  int s = 1,
  int sy = 1,
  int ss = 1,
}) =>
    UhpabAttempt.sat(
      subjectId: id,
      subjectName: id.toUpperCase(),
      year: y,
      semester: s,
      sitting: sitting,
      sittingYear: sy,
      sittingSemester: ss,
      mark: mark,
      attempt: attempt,
    );

UhpabAttempt hMissed(String id, int sitting, {int sy = 1, int ss = 1}) =>
    UhpabAttempt.missed(
      subjectId: id,
      subjectName: id.toUpperCase(),
      year: 1,
      semester: 1,
      sitting: sitting,
      sittingYear: sy,
      sittingSemester: ss,
    );

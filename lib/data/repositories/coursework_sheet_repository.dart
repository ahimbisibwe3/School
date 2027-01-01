import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/utils/class_catalogue.dart';
import '../models/coursework_settings.dart';
import '../models/coursework_sheet.dart';
import '../models/student_record.dart';
import '../models/student_status.dart';
import '../models/subject.dart';
import '../services/connectivity_guard.dart';

part 'coursework_sheet_repository_sheets.dart';
part 'coursework_sheet_repository_send_back.dart';
part 'coursework_sheet_repository_sync.dart';
part 'coursework_sheet_repository_plan.dart';
part 'coursework_sheet_repository_edit.dart';

/// The marking sheets and the marks tutors enter on them.
class CourseworkSheetRepository {
  final FirebaseFirestore _firestore;
  CourseworkSheetRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// What each subject's sheets should hold now: one sheet per subject and
  /// set that has students in that subject's year and semester. A retake set
  /// is listed with every set of the class that teaches the failed subject.
  static List<CourseworkSheet> sheetsFor({
    required List<StudentRecord> students,
    required List<Subject> subjects,
    required CourseworkSettings settings,
  }) =>
      _sheetsFor(students, subjects, settings);
}

import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/errors/app_failure.dart';
import '../models/director_report.dart';
import '../services/connectivity_guard.dart';

part 'director_report_repository_reports.dart';
part 'director_report_repository_future.dart';
part 'director_report_repository_release.dart';

/// Reports released to Directors. Rules re-check every write: only the
/// Principal or Deputy releases, and a released report never changes.
class DirectorReportRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  DirectorReportRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;
}

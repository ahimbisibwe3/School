import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/timetable.dart';
import '../models/trash_item.dart';
import 'trash_repository.dart';
import '../services/connectivity_guard.dart';
import '../services/reminder_refresh.dart';
import 'dart:async';

part 'timetable_repository_col.dart';
part 'timetable_repository_save.dart';

/// Timetables; one-shot reads to save quota.
class TimetableRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  TimetableRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;
}

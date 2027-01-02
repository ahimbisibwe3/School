import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/errors/app_failure.dart';
import '../models/calendar_event.dart';
import '../models/semester_end.dart';
import '../services/connectivity_guard.dart';
import '../services/reminder_refresh.dart';

/// `calendar_events`: dated exams, activities and holidays. Anyone signed in
/// as staff, a student or a parent reads; the Registrar writes (rules).
class CalendarEventRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CalendarEventRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('calendar_events');

  static List<CalendarEvent> _events(
          QuerySnapshot<Map<String, dynamic>> snap) =>
      [
        for (final d in snap.docs)
          if (CalendarEvent.fromMap(d.id, d.data()) case final e?) e,
      ]..sort((a, b) => a.date.compareTo(b.date));

  /// Events that have not ended before [today], for the Registrar's list.
  Stream<List<CalendarEvent>> watchFrom(DateTime today) => _col
      .where('endDate', isGreaterThanOrEqualTo: SemesterEnd.format(today))
      .snapshots()
      .map(_events);

  /// The same, read once (from the cache when offline), for a phone's alarms.
  Future<List<CalendarEvent>> fetchFrom(DateTime today) async {
    final snap = await _col
        .where('endDate', isGreaterThanOrEqualTo: SemesterEnd.format(today))
        .get();
    return _events(snap);
  }

  Future<void> add(CalendarEvent event) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    try {
      await _col.add({
        ...event.toMap(),
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      unawaited(ReminderRefresh.announce());
    } on FirebaseException catch (e) {
      throw _failure(e);
    }
  }

  Future<void> delete(String id) async {
    await ConnectivityGuard.requireOnline();
    try {
      await _col.doc(id).delete();
      unawaited(ReminderRefresh.announce());
    } on FirebaseException catch (e) {
      throw _failure(e);
    }
  }

  AppFailure _failure(FirebaseException e) => e.code == 'permission-denied'
      ? const UnauthorizedActionFailure(
          'Only the Registrar can change the school calendar.')
      : const UnknownFailure(
          'Could not save. Check your connection and try again.');
}

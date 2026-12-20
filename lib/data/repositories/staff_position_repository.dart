import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/staff_position.dart';
import '../models/staff_application.dart';
import '../../core/constants/position_suggestions.dart';
import '../services/connectivity_guard.dart';

part 'staff_position_repository_firestore.dart';
part 'staff_position_repository_map_error.dart';

/// Custom positions; public read, Principal level writes.
class StaffPositionRepository {
  static const maxTitleLength = 60;

  final FirebaseFirestore? _injectedFirestore;
  final FirebaseAuth? _injectedAuth;

  StaffPositionRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _injectedFirestore = firestore,
        _injectedAuth = auth;

  /// Rejects blank, long or duplicate names.
  Future<void> addPosition(String rawTitle) async {
    await ConnectivityGuard.requireOnline();
    final title = rawTitle.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (title.length < 2) {
      throw const StaffManagementFailure('Enter a position name.');
    }
    if (title.length > maxTitleLength) {
      throw const StaffManagementFailure(
        'That name is too long (60 characters at most).',
      );
    }
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }

    final lower = title.toLowerCase();
    if (StaffApplication.isSeniorTitle(title) || isTutorTitle(title)) {
      throw StaffManagementFailure('"$title" cannot be added to the list.');
    }
    if (StaffPosition.defaults.any((p) => p.title.toLowerCase() == lower)) {
      throw StaffManagementFailure('"$title" is already in the list.');
    }

    await const VerificationGate().holdLazy(
      PendingType.positionAdd,
      target: rawTitle.trim(),
      summary: () async => 'Add the position "${rawTitle.trim()}"',
      payload: () => {'title': rawTitle.trim()},
    );
    try {
      final existing = await fetchCustomPositions();
      if (existing.any((p) => p.title.toLowerCase() == lower)) {
        throw StaffManagementFailure('"$title" is already in the list.');
      }
      await _positions.add({
        'title': title,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': uid,
      });
    } catch (e) {
      throw _mapError(e);
    }
  }
}

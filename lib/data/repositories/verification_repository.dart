import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/pending_action.dart';
import '../services/approval_announcer.dart';
import '../services/connectivity_guard.dart';

part 'verification_repository_firestore.dart';
part 'verification_repository_queue_in_batch.dart';

/// Auto-verify switches and pending actions.
class VerificationRepository {
}

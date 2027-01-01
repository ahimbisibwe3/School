import 'dart:async';
import '../services/approval_announcer.dart';
import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import 'verification_repository.dart';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/public_post.dart';
import '../services/storage_service.dart';
import '../services/connectivity_guard.dart';

part 'public_post_repository_posts.dart';
part 'public_post_repository_moderate.dart';
part 'public_post_repository_create.dart';

/// A picture or document chosen for a new post.
typedef PostFile = ({String name, File file});

/// Public Space reads and writes. One-shot reads to save free quota.
class PublicPostRepository {
  static const _gate = VerificationGate();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  final StorageService _storage;

  PublicPostRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    StorageService? storage,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _storage = storage ?? StorageService();

  /// A safe, unique stored name that keeps the file's extension.
  static String storedName(int index, String name) {
    final safe = name.replaceAll(RegExp(r'[\\/\x00-\x1f]'), '_');
    final short =
        safe.length > 150 ? safe.substring(safe.length - 150) : safe;
    return '${index + 1}_$short';
  }

  static String _clip(String text) =>
      text.length > 300 ? text.substring(0, 300) : text;
}

import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/notice.dart';
import '../models/post_version.dart';
import '../models/public_post.dart';
import 'notice_repository.dart';
import '../services/connectivity_guard.dart';

part 'public_post_history_posts.dart';
part 'public_post_history_remove_by_id.dart';

/// Edit, hide, remove and log posts. Nothing is erased; rules decide who.
class PublicPostHistoryRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  PublicPostHistoryRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;
}

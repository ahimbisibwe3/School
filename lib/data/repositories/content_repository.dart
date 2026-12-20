import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/content_item.dart';
import '../services/storage_service.dart';
import '../../core/authorization/tutor_authorization_checker.dart';
import '../../core/constants/content_types.dart';
import '../../core/errors/app_failure.dart';
import '../services/connectivity_guard.dart';

part 'content_repository_content.dart';
part 'content_repository_watch_main_list.dart';
part 'content_repository_categories_used_by.dart';

/// Uploads and archive. NEVER auto-archive older files on
/// upload.
class ContentRepository {
  final FirebaseFirestore _firestore;
  final StorageService _storageService;
  final TutorAuthorizationChecker _authChecker;

  ContentRepository({
    FirebaseFirestore? firestore,
    StorageService? storageService,
    TutorAuthorizationChecker? authChecker,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storageService = storageService ?? StorageService(),
        _authChecker = authChecker ?? TutorAuthorizationChecker();
}

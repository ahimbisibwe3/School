import 'dart:async';

import 'package:flutter/foundation.dart';
import '../data/repositories/tutor_repository.dart';
import '../data/models/tutor_account.dart';
import '../data/models/tutor_assignment.dart';
import '../data/models/subject.dart';
import '../core/errors/app_failure.dart';
import '../data/services/access_cleanup.dart';

part 'tutor_provider_last_error.dart';
part 'tutor_provider_update_tutor_status.dart';

/// Tutor's own actions and Registrar actions; rules enforce who.
class TutorProvider extends ChangeNotifier {
  final TutorRepository _repository;

  TutorProvider({TutorRepository? repository})
      : _repository = repository ?? TutorRepository();

  AppFailure? _lastError;
  bool _isProcessing = false;
}

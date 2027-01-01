import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/storage_config.dart';
import '../../core/errors/app_failure.dart';
import '../models/student_question.dart';
import '../services/connectivity_guard.dart';

part 'question_repository_db.dart';
part 'question_repository_photo.dart';

class QuestionFailure extends AppFailure {
  const QuestionFailure(super.message);
}

/// Student questions. The Worker creates them; rules decide who reads,
/// answers and removes.
class QuestionRepository {
}

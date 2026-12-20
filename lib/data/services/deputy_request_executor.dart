import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/constants/staff_roles.dart';
import '../../core/errors/app_failure.dart';
import '../models/director_report.dart';
import '../models/pending_action.dart';
import '../models/public_post.dart';
import '../models/staff_account.dart';
import '../models/staff_application.dart';
import '../models/tutor_account.dart';
import '../repositories/account_exit_repository.dart';
import '../repositories/director_report_repository.dart';
import '../repositories/public_post_history.dart';
import '../repositories/public_post_repository.dart';
import '../repositories/registration_repository.dart';
import '../repositories/staff_application_repository.dart';
import '../repositories/staff_position_repository.dart';
import '../repositories/staff_repository.dart';
import '../repositories/tutor_repository.dart';
import 'access_cleanup.dart';

part 'deputy_request_executor_apply.dart';
part 'deputy_request_executor_me.dart';
part 'deputy_request_executor_groups.dart';

/// Carries out the Deputy's approved requests, as the Principal.
class DeputyRequestExecutor {
}

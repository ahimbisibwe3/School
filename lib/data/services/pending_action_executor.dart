import 'academic_request_executor.dart';
import 'dart:async';
import 'student_request_executor.dart';

import 'deputy_request_executor.dart';
import '../../core/constants/academic_structure.dart';
import '../../core/errors/app_failure.dart';
import '../models/attendance.dart';
import '../models/carried_balance.dart';
import '../models/circular.dart';
import '../models/circular_class.dart';
import '../models/circular_dates.dart';
import '../models/circular_issue.dart';
import '../models/circular_reminder.dart';
import '../models/circular_receipt.dart';
import '../models/coursework.dart';
import '../models/discipline_case.dart';
import '../models/intake.dart';
import '../models/pending_action.dart';
import '../models/placement.dart';
import '../models/trash_item.dart';
import '../models/tutor_account.dart';
import '../models/student_fee.dart';
import '../models/office_alert.dart';
import '../models/student_contact.dart';
import '../models/uhpab.dart';
import '../models/uhpab_attempt.dart';
import '../models/uhpab_registration.dart';
import '../repositories/account_exit_repository.dart';
import '../repositories/attendance_repository.dart';
import '../repositories/circular_repository.dart';
import '../repositories/coursework_repository.dart';
import '../repositories/discipline_repository.dart';
import '../repositories/fee_repository.dart';
import '../repositories/intake_repository.dart';
import '../repositories/placement_repository.dart';
import '../repositories/student_contact_repository.dart';
import '../repositories/student_number_repository.dart';
import '../repositories/student_reentry_repository.dart';
import '../repositories/student_repository.dart';
import '../repositories/trash_repository.dart';
import '../repositories/tutor_repository.dart';
import 'access_cleanup.dart';
import '../repositories/uhpab_attempt_repository.dart';
import '../repositories/uhpab_repository.dart';

part 'pending_action_executor_apply.dart';
part 'pending_action_executor_apply2.dart';
part 'pending_action_executor_apply_classroom.dart';
part 'pending_action_executor_apply_uhpab.dart';
part 'pending_action_executor_apply_intake_student.dart';
part 'pending_action_executor_apply_tutor_fee.dart';
part 'pending_action_executor_apply_circular.dart';
part 'pending_action_executor_apply_delegated.dart';
part 'pending_action_executor_suspend_tutor.dart';

/// Runs an approved proposal via the same repository method.
class PendingActionExecutor {
}

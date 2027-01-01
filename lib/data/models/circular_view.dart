import 'circular_payment.dart';
import 'circular_plan.dart';
import 'circular_reminder_view.dart';
import 'circular_requirement.dart';
import 'circular_view_extras.dart';
import 'fee_line.dart';

export 'circular_view_extras.dart';

part 'circular_view_from_json.dart';

/// One student's circular as the Worker returns it, the copy given to him: the wording, the fees,
/// plan and requirements of their own class, and their own balance.
class CircularView {
  final String semester;
  final String title;
  final String intro;
  final String closing;
  final CircularPayment payment;
  final String studentName;
  final String classKey;
  final String classLabel;
  final List<FeeLine> lines;
  final int total;
  final CircularPlan plan;
  final List<CircularRequirement> requirements;
  final CircularReporting? reporting;
  final CircularBalanceView? balance;
  final CircularIssuedInfo issued;

  /// Details about the student the Bursar chose to show, as (label, value).
  final List<(String, String)> bio;

  /// The parts the Bursar took out of this student's circular, by name:
  /// before, fees, plan, requirements, payment, reporting.
  final Set<String> removed;

  /// Reminders sent to this student this semester, oldest first.
  final List<ReminderView> reminders;

  const CircularView({
    required this.semester,
    required this.title,
    required this.intro,
    required this.closing,
    required this.payment,
    required this.studentName,
    required this.classKey,
    required this.classLabel,
    required this.lines,
    required this.total,
    required this.plan,
    required this.requirements,
    this.reporting,
    this.balance,
    this.issued = const CircularIssuedInfo(),
    this.bio = const [],
    this.removed = const {},
    this.reminders = const [],
  });

  factory CircularView.fromJson(Map<String, dynamic> json) =>
      _circularViewFromJson(json);
}

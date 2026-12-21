import 'circular_payment.dart';
import 'circular_plan.dart';
import 'circular_reminder_view.dart';
import 'circular_requirement.dart';
import 'circular_view_extras.dart';
import 'fee_line.dart';

export 'circular_view_extras.dart';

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

  factory CircularView.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> map(String key) =>
        Map<String, dynamic>.from(json[key] as Map);
    final circular = map('circular');
    // An uploaded file has no fee block of its own.
    final cls = json['class'] == null ? <String, dynamic>{} : map('class');
    return CircularView(
      semester: circular['semester'] as String,
      title: circular['title'] as String? ?? '',
      intro: circular['intro'] as String? ?? '',
      closing: circular['closing'] as String? ?? '',
      payment: CircularPayment.fromMap(
        Map<String, dynamic>.from(circular['payment'] as Map? ?? const {}),
      ),
      studentName: map('student')['name'] as String? ?? '',
      classKey: cls['classKey'] as String? ?? '',
      classLabel: cls['label'] as String? ?? '',
      lines: [
        for (final l in cls['lines'] as List? ?? const [])
          FeeLine.fromMap(Map<String, dynamic>.from(l as Map)),
      ],
      total: (cls['total'] as num?)?.toInt() ?? 0,
      plan: CircularPlan.fromMap(
        Map<String, dynamic>.from(cls['plan'] as Map? ?? const {}),
      ),
      requirements: [
        for (final r in cls['requirements'] as List? ?? const [])
          CircularRequirement.fromMap(Map<String, dynamic>.from(r as Map)),
      ],
      reporting: json['dates'] == null
          ? null
          : CircularReporting.fromJson(map('dates')),
      balance: json['balance'] == null
          ? null
          : CircularBalanceView.fromJson(map('balance')),
      issued: json['issued'] == null
          ? const CircularIssuedInfo()
          : CircularIssuedInfo.fromJson(map('issued')),
      bio: [
        for (final r in circular['bio'] as List? ?? const [])
          if (r is Map && r['label'] is String && r['value'] is String)
            (r['label'] as String, r['value'] as String),
      ],
      removed: {
        for (final r in json['removed'] as List? ?? const [])
          if (r is String) r,
      },
      reminders: [
        for (final r in json['reminders'] as List? ?? const [])
          ReminderView.fromJson(Map<String, dynamic>.from(r as Map)),
      ],
    );
  }
}

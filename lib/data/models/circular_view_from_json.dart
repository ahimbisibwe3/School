part of 'circular_view.dart';

CircularView _circularViewFromJson(Map<String, dynamic> json) {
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

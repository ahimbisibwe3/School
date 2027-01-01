part of 'circular.dart';

Circular _circularFromMap(
  String semester,
  Map<String, dynamic> map,
  DateTime? publishedAt,
) =>
      Circular(
        semester: semester,
        title: map['title'] as String? ?? '',
        scope: CircularScope.fromKey(map['scope'] as String?),
        target: map['target'] as String? ?? '',
        bio: {
          ...Circular.defaultBio,
          for (final e in Map<String, dynamic>.from(map['bio'] as Map? ?? const {}).entries)
            if (e.value is bool && Circular.bioFields.containsKey(e.key))
              e.key: e.value as bool,
        },
        hidden: [
          for (final h in map['hide'] as List? ?? const [])
            if (Circular.sections.containsKey(h)) h as String,
        ],
        status: map['status'] == 'published'
            ? CircularStatus.published
            : CircularStatus.draft,
        intro: map['intro'] as String? ?? '',
        closing: map['closing'] as String? ?? '',
        payment: CircularPayment.fromMap(
          Map<String, dynamic>.from(map['payment'] as Map? ?? const {}),
        ),
        publishedAt: publishedAt,
      );

List<String> _circularProblems(Circular c) => [
        if (!Circular.isCircularId(c.semester)) 'This circular has no valid id.',
        if (c.target.isEmpty || c.target.length > 60)
          'Say who the circular is for.',
        if (c.title.trim().isEmpty || c.title.trim().length > 120)
          'Give the circular a title of up to 120 letters.',
        if (c.intro.length > 2000 || c.closing.length > 2000)
          'The opening and closing wording are limited to 2000 letters each.',
        if (c.payment.bankName.length > 60 ||
            c.payment.accountName.length > 80 ||
            c.payment.accountNumber.length > 30)
          'A bank detail is too long.',
      ];

String _circularNewId(CircularScope scope, String target, DateTime now) {
    String two(int n) => n.toString().padLeft(2, '0');
    final safe = target.trim().replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-');
    return '${now.year}${two(now.month)}${two(now.day)}-'
        '${two(now.hour)}${two(now.minute)}-${scope.key}-$safe';
}

bool _circularIsId(String id) =>
    RegExp(r'^\d{8}-\d{4}-(class|set|student)-[A-Za-z0-9-]{1,48}$')
        .hasMatch(id);

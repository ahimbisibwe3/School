import 'dart:convert';
import 'result_document.dart';

/// Stores a [ResultDocument] as text, so that it can be saved for signing and
/// printed later exactly as the Registrar prepared it.
extension ResultDocumentJson on ResultDocument {
  String toJsonText() => jsonEncode({
        'wording': wording,
        'title': title,
        'details': [
          for (final d in details) {'label': d.label, 'value': d.value},
        ],
        'sections': [
          for (final s in sections)
            {
              'heading': s.heading,
              'summary': s.summary,
              'rows': [
                for (final r in s.rows)
                  {
                    'unit': r.unit,
                    'coursework': r.coursework,
                    'uhpab': r.uhpab,
                    'grade': r.grade,
                    'points': r.points,
                  },
              ],
            },
        ],
      });

  /// The document saved by [toJsonText]; missing parts come back empty.
  static ResultDocument fromJsonText(String text) {
    final map = jsonDecode(text) as Map<String, dynamic>;
    String str(Object? v) => v is String ? v : '';
    List<Map<String, dynamic>> list(Object? v) => [
          if (v is List)
            for (final e in v)
              if (e is Map<String, dynamic>) e,
        ];
    return ResultDocument(
      wording: {
        for (final e in ((map['wording'] as Map?) ?? {}).entries)
          '${e.key}': str(e.value),
      },
      title: str(map['title']),
      details: [
        for (final d in list(map['details']))
          ResultDetail(str(d['label']), str(d['value'])),
      ],
      sections: [
        for (final s in list(map['sections']))
          ResultSection(
            heading: str(s['heading']),
            summary: str(s['summary']),
            rows: [
              for (final r in list(s['rows']))
                ResultRow(
                  unit: str(r['unit']),
                  coursework: str(r['coursework']),
                  uhpab: str(r['uhpab']),
                  grade: str(r['grade']),
                  points: str(r['points']),
                ),
            ],
          ),
      ],
    );
  }
}

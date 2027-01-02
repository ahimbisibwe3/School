/// One cell. ARGB colours (null = default); short keys save space.
class TimetableCell {
  final String text;
  final int? bg;
  final int? fg;
  final bool bold;
  final bool italic;

  /// 0 left, 1 centre, 2 right.
  final int align;

  /// 0 small, 1 normal, 2 large.
  final int size;

  /// 0 the app font (Roboto), 1 serif, 2 sans, 3 typewriter.
  final int font;

  /// The family for each [font]; null is the app font.
  static const List<String?> fontFamilies = [
    null,
    'PTSerif',
    'PTSans',
    'CourierPrime',
  ];
  static const List<String> fontLabels = [
    'Roboto',
    'PT Serif',
    'PT Sans',
    'Courier Prime',
  ];

  /// The subject picked for a class box, '' for typed text. Reminders find the
  /// lesson's tutor by it.
  final String subjectId;

  /// A time box (first column) of a class timetable: minutes after midnight.
  final int? start;
  final int? end;

  const TimetableCell({
    this.subjectId = '',
    this.start,
    this.end,
    this.text = '',
    this.bg,
    this.fg,
    this.bold = false,
    this.italic = false,
    this.align = 0,
    this.size = 1,
    this.font = 0,
  });

  bool get isEmpty =>
      text.isEmpty &&
      bg == null &&
      fg == null &&
      !bold &&
      !italic &&
      align == 0 &&
      size == 1 &&
      font == 0 &&
      subjectId.isEmpty &&
      start == null &&
      end == null;

  TimetableCell copyWith({
    String? text,
    int? bg,
    int? fg,
    bool clearBg = false,
    bool clearFg = false,
    bool? bold,
    bool? italic,
    int? align,
    int? size,
    int? font,
    String? subjectId,
    int? start,
    int? end,
    bool clearTimes = false,
  }) {
    return TimetableCell(
      // Text typed over a picked subject is no longer that subject.
      subjectId: subjectId ??
          (text == null || text == this.text ? this.subjectId : ''),
      start: clearTimes ? null : (start ?? this.start),
      end: clearTimes ? null : (end ?? this.end),
      text: text ?? this.text,
      bg: clearBg ? null : (bg ?? this.bg),
      fg: clearFg ? null : (fg ?? this.fg),
      bold: bold ?? this.bold,
      italic: italic ?? this.italic,
      align: align ?? this.align,
      size: size ?? this.size,
      font: font ?? this.font,
    );
  }

  Map<String, dynamic> toMap() => {
        if (text.isNotEmpty) 't': text,
        if (bg != null) 'b': bg,
        if (fg != null) 'f': fg,
        if (bold) 'B': true,
        if (italic) 'I': true,
        if (align != 0) 'a': align,
        if (size != 1) 's': size,
        if (font != 0) 'n': font,
        if (subjectId.isNotEmpty) 'u': subjectId,
        if (start != null) 'F': start,
        if (end != null) 'T': end,
      };

  factory TimetableCell.fromMap(Map<String, dynamic> map) => TimetableCell(
        text: (map['t'] as String?) ?? '',
        subjectId: (map['u'] as String?) ?? '',
        start: (map['F'] as num?)?.toInt(),
        end: (map['T'] as num?)?.toInt(),
        bg: (map['b'] as num?)?.toInt(),
        fg: (map['f'] as num?)?.toInt(),
        bold: (map['B'] as bool?) ?? false,
        italic: (map['I'] as bool?) ?? false,
        align: ((map['a'] as num?)?.toInt() ?? 0).clamp(0, 2),
        size: ((map['s'] as num?)?.toInt() ?? 1).clamp(0, 2),
        font: ((map['n'] as num?)?.toInt() ?? 0)
            .clamp(0, fontFamilies.length - 1),
      );
}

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

  const TimetableCell({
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
      font == 0;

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
  }) {
    return TimetableCell(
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
      };

  factory TimetableCell.fromMap(Map<String, dynamic> map) => TimetableCell(
        text: (map['t'] as String?) ?? '',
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

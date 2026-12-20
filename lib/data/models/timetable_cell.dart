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

  const TimetableCell({
    this.text = '',
    this.bg,
    this.fg,
    this.bold = false,
    this.italic = false,
    this.align = 0,
    this.size = 1,
  });

  bool get isEmpty =>
      text.isEmpty &&
      bg == null &&
      fg == null &&
      !bold &&
      !italic &&
      align == 0 &&
      size == 1;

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
  }) {
    return TimetableCell(
      text: text ?? this.text,
      bg: clearBg ? null : (bg ?? this.bg),
      fg: clearFg ? null : (fg ?? this.fg),
      bold: bold ?? this.bold,
      italic: italic ?? this.italic,
      align: align ?? this.align,
      size: size ?? this.size,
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
      };

  factory TimetableCell.fromMap(Map<String, dynamic> map) => TimetableCell(
        text: (map['t'] as String?) ?? '',
        bg: (map['b'] as num?)?.toInt(),
        fg: (map['f'] as num?)?.toInt(),
        bold: (map['B'] as bool?) ?? false,
        italic: (map['I'] as bool?) ?? false,
        align: ((map['a'] as num?)?.toInt() ?? 0).clamp(0, 2),
        size: ((map['s'] as num?)?.toInt() ?? 1).clamp(0, 2),
      );
}

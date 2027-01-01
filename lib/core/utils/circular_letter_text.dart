part of 'result_pdf.dart';

// The circular is laid out like the school's printed letter: Times type, a
// centred letterhead, numbered sections and ruled tables. The pieces that
// draw it are here; the sections themselves are in circular_pdf_parts.dart.

/// A piece of a paragraph and whether it is bold.
typedef _Span = (String, bool);

/// Points [text] takes in Times at [size].
double _tw(String text, num size, {bool bold = false}) {
  final table = bold ? _timesBold : _timesRoman;
  var units = 0;
  for (final c in text.runes) {
    if (c >= 32 && c <= 126) {
      units += table[c - 32];
    } else if (c == 0x2015 || c == 0x2014) {
      units += 1000;
    } else {
      units += 500;
    }
  }
  return units * size / 1000;
}

double _lineWidth(List<_Span> line, int size) {
  var width = 0.0;
  for (var i = 0; i < line.length; i++) {
    width += _tw(line[i].$1, size, bold: line[i].$2);
    if (i > 0) width += _tw(' ', size);
  }
  return width;
}

/// A numbered heading in capitals, kept with the line that follows it.
void _numbered(_ResultLayout page, int number, String title) {
  page.need(64);
  page.y -= 4;
  _para(page, [('$number. ${title.toUpperCase()}', true)], after: 2);
}

/// One table cell.
class _Cell {
  const _Cell(this.text, {this.bold = false, this.left = false});
  final String text;
  final bool bold;

  /// Text from the left edge; otherwise centred.
  final bool left;
}

/// The classes with the same [key], in the order they first appear.
List<List<CircularClass>> _sameBy(
  List<CircularClass> blocks,
  String Function(CircularClass) key,
) {
  final groups = <String, List<CircularClass>>{};
  for (final b in blocks) {
    groups.putIfAbsent(key(b), () => []).add(b);
  }
  return groups.values.toList();
}

/// Who a group is: "All students", "DND (1:2) students" or "A and B students".
String _who(List<CircularClass> group, int classes) {
  if (classes > 1 && group.length == classes) return 'All students';
  final labels = [for (final b in group) b.label];
  final names = labels.length == 1
      ? labels.first
      : '${labels.sublist(0, labels.length - 1).join(', ')} and ${labels.last}';
  return '$names students';
}

const _timesRoman = <int>[
  250, 333, 408, 500, 500, 833, 778, 180, 333, 333, 500, 564,
  250, 333, 250, 278, 500, 500, 500, 500, 500, 500, 500, 500,
  500, 500, 278, 278, 564, 564, 564, 444, 921, 722, 667, 667,
  722, 611, 556, 722, 722, 333, 389, 722, 611, 889, 722, 722,
  556, 722, 667, 556, 611, 722, 722, 944, 722, 722, 611, 333,
  278, 333, 469, 500, 333, 444, 500, 444, 500, 444, 333, 500,
  500, 278, 278, 500, 278, 778, 500, 500, 500, 500, 333, 389,
  278, 500, 500, 722, 500, 500, 444, 480, 200, 480, 541,
];

const _timesBold = <int>[
  250, 333, 555, 500, 500, 1000, 833, 278, 333, 333, 500, 570,
  250, 333, 250, 278, 500, 500, 500, 500, 500, 500, 500, 500,
  500, 500, 333, 333, 570, 570, 570, 500, 930, 722, 667, 722,
  722, 667, 611, 778, 778, 389, 500, 778, 667, 944, 722, 778,
  611, 778, 722, 556, 667, 722, 722, 1000, 722, 722, 667, 333,
  278, 333, 581, 500, 333, 500, 556, 444, 556, 444, 333, 500,
  556, 278, 333, 556, 278, 833, 556, 500, 556, 556, 444, 389,
  333, 556, 500, 722, 500, 500, 444, 394, 220, 394, 520,
];

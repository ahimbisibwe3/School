part of 'result_pdf.dart';

/// The width of each class column in the set table.
const _setColumn = 105;

/// [text] cut with "..." until it fits [maxWidth] points at [size].
String _fit(String text, int size, int maxWidth) {
  if (_width(text, size) <= maxWidth) return text;
  var t = text;
  while (t.length > 1 && _width('$t...', size) > maxWidth) {
    t = t.substring(0, t.length - 1);
  }
  return '$t...';
}

/// How a line relates to the classes: the same for all, different, or for
/// some classes only.
String _setTag(List<String?> values, List<String> labels) {
  final present = [
    for (var i = 0; i < values.length; i++)
      if (values[i] != null) i,
  ];
  if (present.length == values.length) {
    return values.toSet().length == 1 ? '(all classes)' : '(differs)';
  }
  return '(${present.map((i) => _fit(labels[i], 9, 70)).join(', ')} only)';
}

/// One table row: the label on the left, one value per class against the
/// right margin; a class without the line shows "-".
void _setRow(
  _ResultLayout page,
  String label,
  List<String?> cells, {
  bool bold = false,
}) {
  page.need(16);
  final room = 545 - _left - cells.length * _setColumn - 8;
  page.put(_fit(label, 9, room), _left, 9, bold);
  for (var i = 0; i < cells.length; i++) {
    final t = cells[i] ?? '-';
    final right = 545 - (cells.length - 1 - i) * _setColumn;
    page.put(t, right - _width(t, 9), 9, bold);
  }
  page.y -= 14;
}

String? _firstOrNull(Iterable<String> values) {
  for (final v in values) {
    return v;
  }
  return null;
}

void _setPlanBody(_ResultLayout page, CircularClass block) {
  _amountRow(
    page,
    'At least, at the start of the semester',
    block.plan.startMinimum,
  );
  for (final i in block.plan.instalments) {
    _amountRow(page, 'By ${_day(i.due)}', i.amount);
  }
  if (block.plan.clearBy.trim().isNotEmpty) {
    page.text('Clear the rest ${block.plan.clearBy.trim()}.');
  }
}

bool _sameDates(CircularDates? a, CircularDates? b) =>
    (a == null && b == null) ||
    (a != null &&
        b != null &&
        a.reportingDate == b.reportingDate &&
        a.reportingTime == b.reportingTime &&
        a.note == b.note);

void _setReporting(_ResultLayout page, CircularDates? dates) {
  if (dates == null || dates.reportingDate.isEmpty) {
    page.text('The reporting date will be announced.');
    return;
  }
  page.text(
    'Report on ${_day(dates.reportingDate)}'
    '${dates.reportingTime.isEmpty ? '' : ' before ${_clock(dates.reportingTime)}'}.',
  );
  if (dates.note.trim().isNotEmpty) page.text(dates.note.trim());
}

/// A set's circular as one page: what is shared is listed once, and a line
/// that differs or belongs to some classes only is marked. Fees and
/// requirements are tables with a column for each class; the payment plan
/// and reporting are printed once when the classes agree. Two or three
/// classes fit; any other number falls back to one class per page.
Uint8List circularSetPdf(
  Circular circular,
  List<CircularClass> blocks, {
  Map<String, CircularDates> dates = const {},
  Uint8List? logo,
  String schoolName = 'configsch',
}) {
  if (blocks.length < 2 || blocks.length > 3) {
    return circularPdf(
      circular,
      blocks,
      dates: dates,
      logo: logo,
      schoolName: schoolName,
    );
  }
  final size = logo == null ? null : jpegSize(logo);
  final page = _ResultLayout(545);
  final labels = [for (final b in blocks) b.label];
  _circularHeading(page, circular, schoolName, size);
  page.text(
    'For: Set ${circular.target} - ${labels.join(' and ')}',
    bold: true,
  );

  _heading(page, '1. School fees');
  _setRow(page, '', [for (final l in labels) _fit(l, 9, _setColumn - 6)],
      bold: true);
  final feeNames = <String>[];
  for (final b in blocks) {
    for (final l in b.lines) {
      if (!feeNames.contains(l.name)) feeNames.add(l.name);
    }
  }
  for (final name in feeNames) {
    final values = [
      for (final b in blocks)
        _firstOrNull([
          for (final l in b.lines)
            if (l.name == name) _grouped(l.amount),
        ]),
    ];
    _setRow(page, '$name ${_setTag(values, labels)}', values);
  }
  page.rule();
  page.y -= 8;
  _setRow(
    page,
    'Total (UGX)',
    [for (final b in blocks) _grouped(b.total)],
    bold: true,
  );

  _heading(page, '2. Payment guidelines');
  final plans = {for (final b in blocks) b.plan.toMap().toString()};
  if (plans.length == 1) {
    page.text('The same for all classes.');
    _setPlanBody(page, blocks.first);
  } else {
    for (final b in blocks) {
      page.text(b.label, bold: true);
      _setPlanBody(page, b);
    }
  }

  _heading(page, '3. Student requirements');
  final itemNames = <String>[];
  for (final b in blocks) {
    for (final r in b.requirements) {
      if (!itemNames.contains(r.name)) itemNames.add(r.name);
    }
  }
  if (itemNames.isEmpty) {
    page.text('None.');
  } else {
    _setRow(page, '', [for (final l in labels) _fit(l, 9, _setColumn - 6)],
        bold: true);
    for (final name in itemNames) {
      final values = [
        for (final b in blocks)
          _firstOrNull([
            for (final r in b.requirements)
              if (r.name == name) r.quantity,
          ]),
      ];
      _setRow(page, '$name ${_setTag(values, labels)}', values);
    }
  }

  final pay = circular.payment;
  _heading(page, '4. Mode of payment');
  if (pay.schoolPay) page.text('Pay through your School Pay code.');
  if (pay.noCash) page.text('Cash is not accepted at the Bursar\'s office.');
  if (pay.bankName.isNotEmpty || pay.accountNumber.isNotEmpty) {
    page.text('Bank: ${pay.bankName}');
    page.text('Account name: ${pay.accountName}');
    page.text('Account number: ${pay.accountNumber}');
  }

  _heading(page, '5. Reporting');
  final byClass = [for (final b in blocks) dates[b.classKey]];
  if (byClass.every((d) => _sameDates(d, byClass.first))) {
    _setReporting(page, byClass.first);
  } else {
    for (var i = 0; i < blocks.length; i++) {
      page.text(blocks[i].label, bold: true);
      _setReporting(page, byClass[i]);
    }
  }
  if (circular.closing.trim().isNotEmpty) {
    page.y -= 6;
    page.text(circular.closing);
  }

  final pages = page.pages;
  for (var i = 0; i < pages.length; i++) {
    pages[i].writeln(
      'BT /F1 8 Tf 500 30 Td (Page ${i + 1} of ${pages.length}) Tj ET',
    );
  }
  return _assemble(
    [for (final p in pages) p.toString()],
    {if (size != null) 'Logo': (logo!, size)},
  );
}

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/academic_structure.dart';
import '../../../core/utils/money.dart';
import '../../../data/models/circular_class.dart';
import '../../../data/models/circular_plan.dart';
import '../../../data/models/circular_requirement.dart';
import '../../../data/models/fee_line.dart';

part 'class_draft_build.dart';

/// Two text boxes for one editable row.
class DraftPair {
  final TextEditingController first;
  final TextEditingController second;

  /// Kept for a requirement, so a saved one keeps its id.
  final String id;

  DraftPair([String a = '', String b = '', String? id])
    : id = id ?? 'r${DateTime.now().microsecondsSinceEpoch}',
      first = TextEditingController(text: a),
      second = TextEditingController(text: b);

  void dispose() {
    first.dispose();
    second.dispose();
  }
}

/// The boxes of one class block while it is being edited.
class ClassDraft {
  final label = TextEditingController();
  final startMinimum = TextEditingController();
  final clearBy = TextEditingController();
  final lines = <DraftPair>[];
  final instalments = <DraftPair>[];
  final requirements = <DraftPair>[];

  ClassDraft([CircularClass? block]) {
    if (block != null) fill(block);
  }

  void fill(CircularClass block) {
    label.text = block.label;
    startMinimum.text = block.plan.startMinimum.toString();
    clearBy.text = block.plan.clearBy;
    _reset(lines, [
      for (final l in block.lines) DraftPair(l.name, l.amount.toString()),
    ]);
    _reset(instalments, [
      for (final i in block.plan.instalments)
        DraftPair(i.amount.toString(), i.due),
    ]);
    _reset(requirements, [
      for (final r in block.requirements) DraftPair(r.name, r.quantity, r.id),
    ]);
  }

  void _reset(List<DraftPair> into, List<DraftPair> rows) {
    for (final p in into) {
      p.dispose();
    }
    into
      ..clear()
      ..addAll(rows);
  }

  /// The whole shillings typed, 0 for blank or invalid.
  static int number(String text) => parseUgx(text) ?? 0;

  int get total => lines.fold(0, (sum, p) => sum + number(p.second.text));

  void dispose() {
    label.dispose();
    startMinimum.dispose();
    clearBy.dispose();
    for (final p in [...lines, ...instalments, ...requirements]) {
      p.dispose();
    }
  }

  CircularClass build(ProgramType type, int year, int semester) =>
      _buildBlock(this, type, year, semester);

  /// Amounts typed in a way that cannot be read as whole shillings.
  List<String> get textProblems => [
    if ([
          ...lines.map((p) => p.second),
          ...instalments.map((p) => p.first),
        ].any((c) => c.text.trim().isNotEmpty && parseUgx(c.text) == null) ||
        (startMinimum.text.trim().isNotEmpty &&
            parseUgx(startMinimum.text) == null))
      'Amounts are whole shillings, like 250000.',
  ];
}

part of 'class_draft.dart';

CircularClass _buildBlock(
  ClassDraft d,
  ProgramType type,
  int year,
  int semester,
) => CircularClass(
  programType: type,
  year: year,
  semester: semester,
  label: d.label.text.trim(),
  lines: [
    for (final p in d.lines)
      FeeLine(
        name: p.first.text.trim(),
        amount: ClassDraft.number(p.second.text),
      ),
  ],
  plan: CircularPlan(
    startMinimum: ClassDraft.number(d.startMinimum.text),
    instalments: [
      for (final p in d.instalments)
        Instalment(
          amount: ClassDraft.number(p.first.text),
          due: p.second.text.trim(),
        ),
    ],
    clearBy: d.clearBy.text.trim(),
  ),
  requirements: [
    for (final p in d.requirements)
      CircularRequirement(
        id: p.id,
        name: p.first.text.trim(),
        quantity: p.second.text.trim(),
      ),
  ],
);

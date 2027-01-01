// ignore_for_file: unused_import
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/utils/circular_issue_pdf.dart';
import 'package:school_app/core/utils/result_pdf.dart';
import 'package:school_app/data/models/carried_balance.dart';
import 'package:school_app/data/models/circular.dart';
import 'package:school_app/data/models/circular_class.dart';
import 'package:school_app/data/models/circular_dates.dart';
import 'package:school_app/data/models/circular_issue.dart';
import 'package:school_app/data/models/circular_plan.dart';
import 'package:school_app/data/models/circular_requirement.dart';
import 'package:school_app/data/models/fee_line.dart';
import 'package:school_app/data/models/school_bio.dart';
import 'package:school_app/data/models/student_draft.dart';

/// The 2026 circular's DNE/DME (1:2) class, from docs/CIRCULAR_BUILD_PLAN.md.
CircularClass dne(int year, int semester) => CircularClass(
  programType: ProgramType.diplomaExtensionNursing,
  year: year,
  semester: semester,
  label: 'DNE/DME ($year:$semester)',
  lines: const [
    FeeLine(name: 'Tuition', amount: 1000000),
    FeeLine(name: 'Clinicals / Domiciliary', amount: 280000),
    FeeLine(name: 'Psychiatric', amount: 250000),
    FeeLine(name: 'Research', amount: 600000),
  ],
  plan: const CircularPlan(
    startMinimum: 1250000,
    instalments: [Instalment(amount: 500000, due: '2027-03-01')],
    clearBy: 'before examinations',
  ),
  requirements: const [
    CircularRequirement(id: 'a', name: 'Surgical gloves', quantity: '2 boxes'),
    CircularRequirement(id: 'b', name: 'Outside brooms', quantity: '2'),
  ],
);

String text(List<int> pdf) => latin1.decode(pdf);

/// The words on the pages in reading order, whatever way the lines broke.
String flat(List<int> pdf) => RegExp(r'\((.*)\) Tj')
    .allMatches(text(pdf))
    .map((m) => m[1]!)
    .join(' ')
    .replaceAll(RegExp(r'\s+'), ' ');

// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/carried_balance.dart';
import 'package:school_app/data/models/circular.dart';
import 'package:school_app/data/models/circular_class.dart';
import 'package:school_app/data/models/circular_dates.dart';
import 'package:school_app/data/models/circular_issue.dart';
import 'package:school_app/data/models/circular_plan.dart';
import 'package:school_app/data/models/circular_requirement.dart';
import 'package:school_app/data/models/fee_line.dart';
import 'package:school_app/data/models/student_draft.dart';

const id = '20270905-0900-student-PN12345';

const circular = Circular(
  semester: id,
  title: 'September 2027',
  intro: 'Dear parent',
  scope: CircularScope.student,
  target: 'PN12345',
);

final block = CircularClass(
  programType: ProgramType.diplomaExtensionNursing,
  year: 1,
  semester: 2,
  label: 'DNE/DME (1:2)',
  lines: const [
    FeeLine(name: 'Tuition', amount: 1000000),
    FeeLine(name: 'Clinicals', amount: 280000),
  ],
  plan: const CircularPlan(startMinimum: 500000),
  requirements: const [
    CircularRequirement(id: 'r1', name: 'Gloves', quantity: '2 boxes'),
  ],
);

StudentDraft start() => StudentDraft.start(
      circular,
      block,
      dates: const CircularDates(reportingDate: '2027-09-20', reportingTime: '17:00'),
      balance: const CarriedBalance.clear(id, 'PN12345'),
      bioValues: const {
        'name': 'Mary Achieng',
        'district': 'Gulu',
        'dateOfBirth': '2006-03-14',
      },
    );

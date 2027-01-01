// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/circular.dart';
import 'package:school_app/data/models/circular_class.dart';
import 'package:school_app/data/models/circular_plan.dart';
import 'package:school_app/data/models/circular_publish_check.dart';
import 'package:school_app/data/models/circular_requirement.dart';
import 'package:school_app/data/models/fee_line.dart';

import 'circular_fixtures.dart';

CircularClass hWith(
  CircularClass c, {
  List<FeeLine>? lines,
  CircularPlan? plan,
  List<CircularRequirement>? requirements,
  String? label,
}) =>
    CircularClass(
      programType: c.programType,
      year: c.year,
      semester: c.semester,
      label: label ?? c.label,
      lines: lines ?? c.lines,
      plan: plan ?? c.plan,
      requirements: requirements ?? c.requirements,
    );

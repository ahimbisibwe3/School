// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/circular_receipt.dart';
import 'package:school_app/data/models/circular_requirement.dart';
import 'package:school_app/data/models/student_fee.dart';
import 'package:school_app/screens/bursar/circular/receipt_rows.dart';

import 'circular_fixtures.dart';

StudentFee fee(String code, String name, int year, int semester) => StudentFee(
      id: StudentFee.idFor(code, year, semester),
      paymentNumber: code,
      admissionNumber: '',
      name: name,
      programType: ProgramType.diplomaExtensionNursing,
      year: year,
      semester: semester,
      tuition: 1000000,
      paid: 0,
    );

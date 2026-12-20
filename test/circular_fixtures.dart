import 'package:configsch_mobile_app/core/constants/academic_structure.dart';
import 'package:configsch_mobile_app/data/models/circular_class.dart';
import 'package:configsch_mobile_app/data/models/circular_plan.dart';
import 'package:configsch_mobile_app/data/models/circular_requirement.dart';
import 'package:configsch_mobile_app/data/models/fee_line.dart';

/// The January 2027 circular, as test data. One semester's figures only.
FeeLine _l(String name, int amount) => FeeLine(name: name, amount: amount);

List<FeeLine> januaryLines({
  bool research = true,
  int psychiatric = 0,
  bool endOfCourse = false,
}) =>
    [
      _l('Tuition', 1000000),
      _l('Clinicals / Domiciliary', 280000),
      _l('Medical', 25000),
      _l('Resource Centre', 50000),
      _l('Guild', 5000),
      _l('Sports', 10000),
      _l('Examination (External)', 230000),
      _l('Examination (Internal)', 150000),
      _l('JIK', 5000),
      if (research) _l('Research', 125000),
      if (psychiatric > 0) _l('Psychiatric', psychiatric),
      if (endOfCourse) _l('Dedication', 50000),
      if (endOfCourse) _l('Graduation', 150000),
    ];

const januaryRequirements = [
  CircularRequirement(id: 'r1', name: 'Surgical gloves', quantity: '2 boxes'),
  CircularRequirement(id: 'r2', name: 'Disposable gloves', quantity: '4 boxes'),
  CircularRequirement(id: 'r3', name: 'Outside brooms', quantity: '2'),
];

CircularPlan januaryPlan(int start) => CircularPlan(
      startMinimum: start,
      instalments: const [Instalment(amount: 500000, due: '2027-03-01')],
      clearBy: 'before examinations',
    );

/// DNE (1:2): research and psychiatric, no end-of-course lines. Total 2,130,000.
CircularClass dneYear1() => CircularClass(
      programType: ProgramType.diplomaExtensionNursing,
      year: 1,
      semester: 2,
      label: 'DNE/DME (1:2)',
      lines: januaryLines(psychiatric: 250000),
      plan: januaryPlan(1250000),
      requirements: januaryRequirements,
    );

/// DND (3:2): research and end-of-course lines. Total 2,080,000.
CircularClass dndYear3() => CircularClass(
      programType: ProgramType.diplomaDirectNursing,
      year: 3,
      semester: 2,
      label: 'DND (3:2)',
      lines: januaryLines(endOfCourse: true),
      plan: januaryPlan(1000000),
      requirements: januaryRequirements,
    );

/// DND (2:2): no research or end-of-course lines. Total 1,755,000.
CircularClass dndYear2() => CircularClass(
      programType: ProgramType.diplomaDirectNursing,
      year: 2,
      semester: 2,
      label: 'DND (2:2)',
      lines: januaryLines(research: false),
      plan: januaryPlan(1000000),
    );

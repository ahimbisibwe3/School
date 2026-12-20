part 'uhpab_unit.dart';
part 'uhpab_document.dart';
part 'uhpab_results.dart';

/// A UHPAB grade on the scale used across Uganda.
class UhpabGrade {
  final String letter;
  final double points;
  final double from;

  const UhpabGrade(this.letter, this.points, this.from);

  static const List<UhpabGrade> scale = [
    UhpabGrade('A', 5.0, 80),
    UhpabGrade('B+', 4.5, 75),
    UhpabGrade('B', 4.0, 70),
    UhpabGrade('C+', 3.5, 65),
    UhpabGrade('C', 3.0, 60),
    UhpabGrade('D+', 2.5, 55),
    UhpabGrade('D', 2.0, 50),
    UhpabGrade('F', 0.0, 0),
  ];

  static UhpabGrade of(double mark) =>
      scale.firstWhere((g) => mark >= g.from, orElse: () => scale.last);
}

/// A mark below this is a retake.
const double kUhpabPass = 50;

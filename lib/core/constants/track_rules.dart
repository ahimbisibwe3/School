import 'academic_structure.dart';

/// A place in a track: a year and a semester of it.
typedef TrackPlace = ({int year, int semester});

/// The gate semester of each track, as data. At the gate any retake is a
/// pushback; before it, failing three papers in a semester is. After it
/// (including the final semester) nobody is pushed back, only given retakes.
const Map<ProgramType, TrackPlace> kGateSemester = {
  ProgramType.certificateMidwifery: (year: 2, semester: 2),
  ProgramType.certificateNursing: (year: 2, semester: 2),
  ProgramType.diplomaDirectMidwifery: (year: 3, semester: 1),
  ProgramType.diplomaDirectNursing: (year: 3, semester: 1),
  ProgramType.diplomaExtensionMidwifery: (year: 1, semester: 2),
  ProgramType.diplomaExtensionNursing: (year: 1, semester: 2),
};

/// The track's last semester, from its semesters per year.
TrackPlace finalSemesterOf(ProgramType type) {
  final perYear = kTrackDefinitions[type]!.semestersPerYear;
  final year = perYear.keys.reduce((a, b) => a > b ? a : b);
  return (year: year, semester: perYear[year]!);
}

/// How far into the track a place is: 1 for Y1S1, counting every semester.
int placeNumber(ProgramType type, int year, int semester) {
  final perYear = kTrackDefinitions[type]!.semestersPerYear;
  var number = 0;
  for (var y = 1; y < year; y++) {
    number += perYear[y] ?? 0;
  }
  return number + semester;
}

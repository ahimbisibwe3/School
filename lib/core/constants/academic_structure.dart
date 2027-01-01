/// Academic tracks. Diploma Direct and Extension differ in length and entry.
enum ProgramType {
  certificateMidwifery,
  certificateNursing,
  diplomaDirectMidwifery,
  diplomaDirectNursing,
  diplomaExtensionMidwifery,
  diplomaExtensionNursing,
}

/// One track. Some years have only one semester; never assume two.
class TrackDefinition {
  final ProgramType type;
  final String label;
  final String durationLabel;

  /// Year -> semester count.
  final Map<int, int> semestersPerYear;

  const TrackDefinition({
    required this.type,
    required this.label,
    required this.durationLabel,
    required this.semestersPerYear,
  });

  /// Total years.
  int get totalYears => semestersPerYear.length;

  /// Semesters in a year; throws for an unknown year rather than guessing.
  int semestersInYear(int year) {
    final count = semestersPerYear[year];
    if (count == null) {
      throw ArgumentError(
        'Year $year does not exist on track "$label" '
        '(valid years: ${semestersPerYear.keys.join(", ")})',
      );
    }
    return count;
  }
}

/// The only definition of the six tracks.
const Map<ProgramType, TrackDefinition> kTrackDefinitions = {
  ProgramType.certificateMidwifery: TrackDefinition(
    type: ProgramType.certificateMidwifery,
    label: 'Certificate – Midwifery',
    durationLabel: '2.5 years',
    semestersPerYear: {1: 2, 2: 2, 3: 1}, // Y3 half-year
  ),
  ProgramType.certificateNursing: TrackDefinition(
    type: ProgramType.certificateNursing,
    label: 'Certificate – Nursing',
    durationLabel: '2.5 years',
    semestersPerYear: {1: 2, 2: 2, 3: 1}, // Y3 half-year
  ),
  ProgramType.diplomaDirectMidwifery: TrackDefinition(
    type: ProgramType.diplomaDirectMidwifery,
    label: 'Diploma Direct Entry – Midwifery',
    durationLabel: '3 years',
    semestersPerYear: {1: 2, 2: 2, 3: 2},
  ),
  ProgramType.diplomaDirectNursing: TrackDefinition(
    type: ProgramType.diplomaDirectNursing,
    label: 'Diploma Direct Entry – Nursing',
    durationLabel: '3 years',
    semestersPerYear: {1: 2, 2: 2, 3: 2},
  ),
  ProgramType.diplomaExtensionMidwifery: TrackDefinition(
    type: ProgramType.diplomaExtensionMidwifery,
    label: 'Diploma Extension – Midwifery',
    durationLabel: '1.5 years',
    semestersPerYear: {1: 2, 2: 1}, // Y2 half-year
  ),
  ProgramType.diplomaExtensionNursing: TrackDefinition(
    type: ProgramType.diplomaExtensionNursing,
    label: 'Diploma Extension – Nursing',
    durationLabel: '1.5 years',
    semestersPerYear: {1: 2, 2: 1}, // Y2 half-year
  ),
};

/// All tracks as a list.
List<TrackDefinition> get kAllTracks => kTrackDefinitions.values.toList();

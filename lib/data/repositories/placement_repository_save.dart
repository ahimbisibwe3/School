part of 'placement_repository.dart';

extension PlacementRepositorySave on PlacementRepository {
  Future<void> save(String admissionNumber, Placement placement) async {
    // Checked here too, so a request approved later cannot slip through.
    final dates = Placement.dateError(placement.startDate, placement.endDate);
    if (dates != null) throw CourseworkFailure(dates);
    // The rules check the dates and the semester; only the app can see the
    // student's other placements, so the overlap is checked here (and again by
    // the Worker when many students are placed at once).
    final overlap = Placement.overlapProblem(placement, await _existing(admissionNumber));
    if (overlap != null) throw CourseworkFailure(overlap);
    await PlacementRepository._gate.hold(
      PendingType.placementSave,
      target: 'student_placements',
      summary: 'Placement at ${placement.hospital} for $admissionNumber',
      payload: () => {
        'admissionNumber': admissionNumber,
        'id': placement.id,
        'placement': placement.toMap(),
      },
    );
    await _write(admissionNumber, placement.id, placement.toMap());
  }
}

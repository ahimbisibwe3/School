part of 'notification_api.dart';

/// Placing many students at once. The Worker writes each student's placement,
/// checks the dates and the student's other placements, and tells the student;
/// one placement for one student is written by the app itself.
extension NotificationApiPlacements on NotificationApi {
  /// One placement for up to [maxPlacementRound] students. Returns who was
  /// placed and who was left out, with the reason for each.
  Future<PlacementRound> assignPlacement({
    required String requestId,
    required List<String> studentIds,
    required Map<String, Object> placement,
  }) async {
    final data = await _post('/placements/assign', {
      'requestId': requestId,
      'studentIds': studentIds,
      'placement': placement,
    });
    return PlacementRound(
      placed: [for (final id in data['placed'] as List? ?? const []) '$id'],
      skipped: [
        for (final s in data['skipped'] as List? ?? const [])
          PlacementSkipped(
            studentId: '${(s as Map)['studentId']}',
            name: '${s['name'] ?? ''}',
            reason: '${s['reason'] ?? ''}',
          ),
      ],
    );
  }
}

/// How many students the Worker places in one request (it has 50 outside
/// calls a run, and each student takes five).
const int maxPlacementRound = 8;

class PlacementSkipped {
  final String studentId;
  final String name;
  final String reason;
  const PlacementSkipped({
    required this.studentId,
    required this.name,
    required this.reason,
  });
}

class PlacementRound {
  final List<String> placed;
  final List<PlacementSkipped> skipped;
  const PlacementRound({required this.placed, required this.skipped});
}

part of 'staff_position_repository.dart';

extension StaffPositionRepositoryMapError on StaffPositionRepository {
  AppFailure _mapError(Object e) {
    if (e is AppFailure) return e;
    if (e is FirebaseException && e.code == 'permission-denied') {
      return const UnauthorizedActionFailure(
        'Only the Principal or Deputy Principal can manage positions.',
      );
    }
    return const StaffManagementFailure(
      'Could not complete that action. Please try again.',
    );
  }
}

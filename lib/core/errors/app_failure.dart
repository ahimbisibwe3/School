
part 'app_failure_auth.dart';

part 'app_failure_storage.dart';

/// Base typed failure thrown by repositories and services.
abstract class AppFailure implements Exception {
  final String message;
  const AppFailure(this.message);

  @override
  String toString() => message;
}

// --- Auth ---

/// Coursework could not be loaded or saved.
class CourseworkFailure extends AppFailure {
  const CourseworkFailure(super.message);
}

/// A fee record could not be saved.
class FeeFailure extends AppFailure {
  const FeeFailure(super.message);
}

/// A circular could not be saved, copied or published.
class CircularFailure extends AppFailure {
  const CircularFailure(super.message);
}

/// The student already has a fee record for that semester.
class FeeRecordExists extends FeeFailure {
  const FeeRecordExists()
      : super('This student already has a record for that semester.');
}

/// Not an error: an assistant's change was queued for the senior to approve.
class SentForApproval extends AppFailure {
  const SentForApproval(String senior)
      : super(
          'Sent to the $senior for approval. Nothing changes until it is '
          'approved, so do not send it again.',
        );
}

// --- Fallback ---

class UnknownFailure extends AppFailure {
  const UnknownFailure([String? detail])
      : super(detail ?? 'Something went wrong. Please try again.');
}

/// An action that needs the internet was tried without it.
class OfflineFailure extends AppFailure {
  const OfflineFailure()
      : super('This needs an internet connection. Connect and try again.');
}

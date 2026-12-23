/// Base typed failure thrown by repositories and services.
abstract class AppFailure implements Exception {
  final String message;
  const AppFailure(this.message);

  @override
  String toString() => message;
}

// --- Auth ---

class AuthFailure extends AppFailure {
  const AuthFailure(super.message);
}

class InvalidCredentialsFailure extends AuthFailure {
  const InvalidCredentialsFailure()
      : super('Incorrect email or password. Please try again.');
}

class AccountSuspendedFailure extends AuthFailure {
  const AccountSuspendedFailure()
      : super('This account has been suspended. Please contact the Principal or Registrar.');
}

class AccountTerminatedFailure extends AuthFailure {
  const AccountTerminatedFailure()
      : super('This account has been terminated.');
}

/// A staff-management action (create, suspend, reactivate, invite) failed.
class StaffManagementFailure extends AppFailure {
  const StaffManagementFailure(super.message);
}

// --- Student lookup ---

class AdmissionNumberNotFoundFailure extends AppFailure {
  const AdmissionNumberNotFoundFailure()
      : super(
          'No student record found for that admission number. '
          'Please check the number or contact Admin.',
        );
}

// --- Permissions ---

class NotAssignedFailure extends AppFailure {
  const NotAssignedFailure()
      : super(
          'You have not been assigned to any subjects yet. '
          'Please contact Admin.',
        );
}

class UnauthorizedActionFailure extends AppFailure {
  const UnauthorizedActionFailure([String? detail])
      : super(detail ?? 'You do not have permission to perform this action.');
}

// --- Uploads ---

class FileTooLargeFailure extends AppFailure {
  const FileTooLargeFailure()
      : super('This file exceeds the 95 MB upload limit.');
}

class UnsupportedFileTypeFailure extends AppFailure {
  const UnsupportedFileTypeFailure()
      : super(
          'This file type is not supported. '
          'Allowed: images, PDF, Excel, and Word.',
        );
}

class UploadFailedFailure extends AppFailure {
  const UploadFailedFailure([String? detail])
      : super(detail ?? 'Upload failed. Please check your connection and try again.');
}

class DownloadFailedFailure extends AppFailure {
  const DownloadFailedFailure([String? detail])
      : super(detail ?? 'Download failed. Please check your connection and try again.');
}

// --- Structure ---

class StructureNotFoundFailure extends AppFailure {
  const StructureNotFoundFailure()
      : super(
          'The academic structure has not been set up yet. '
          'Please contact Admin.',
        );
}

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

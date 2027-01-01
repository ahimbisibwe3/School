part of 'app_failure.dart';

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

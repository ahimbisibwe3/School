part of 'student_provider.dart';

/// Where a student is in the sign-in steps. The account decides it, never a
/// saved student number.
enum StudentStage {
  /// Not signed in as a student.
  signedOut,

  /// Asking the server where this account stands.
  checking,

  /// Email sign-in whose address is not verified yet.
  verifyEmail,

  /// Signed in, no student number linked: "Welcome to configsch".
  welcome,

  /// The form: student number, full names and the activation code.
  claim,

  /// Linked: the dashboard.
  active,

  /// The server could not be reached or the record is missing; Retry.
  error,
}

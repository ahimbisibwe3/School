part of 'pending_action_executor.dart';

extension PendingActionExecutorUhpab on PendingActionExecutor {
  Future<void>? _applyUhpab(
    PendingType type,
    Map<String, dynamic> p,
  ) {
    String text(String key) => p[key] as String;

    UhpabDocument file() =>
        UhpabDocument.fromMap(text('id'), p['document'] as Map);

    switch (type) {
      case PendingType.resultClearance:
        return UhpabRepository()
            .setAllowed(text('studentNumber'), p['allowed'] as bool);
      case PendingType.uhpabUnitSave:
        return UhpabRepository().saveUnit(
          text('studentNumber'),
          UhpabUnit.fromMap(text('subjectId'), p['unit'] as Map),
        );
      case PendingType.uhpabUnitDelete:
        return UhpabRepository().deleteUnit(text('studentNumber'), text('subjectId'));
      case PendingType.uhpabFileSave:
        final document = file();
        // The stored path is built from the name, so it must be a safe one.
        if (UhpabDocument.safeName(document.name) != document.name) {
          throw const UnknownFailure('This file name is not allowed.');
        }
        return UhpabRepository().saveDocument(text('studentNumber'), document);
      case PendingType.uhpabFileDelete:
        final document = file();
        if (UhpabDocument.safeName(document.name) != document.name) {
          throw const UnknownFailure('This file name is not allowed.');
        }
        return UhpabRepository().deleteDocument(text('studentNumber'), document);
      case PendingType.uhpabSittingSave:
        return UhpabAttemptRepository().recordSitting(
          personId: text('personId'),
          studentNumber: text('studentNumber'),
          attempt: UhpabAttempt.fromMap(p['attempt'] as Map),
        );
      case PendingType.uhpabSittingCorrect:
        return UhpabAttemptRepository().correctSitting(
          personId: text('personId'),
          studentNumber: text('studentNumber'),
          corrected: UhpabAttempt.fromMap(p['attempt'] as Map),
          latest: p['latest'] == true,
          published: p['published'] == true,
          flagged: p['flagged'] == true,
        );
      case PendingType.uhpabRegistrationSave:
        return UhpabAttemptRepository().saveRegistration(
          text('studentNumber'),
          UhpabRegistration.fromRecord(
            Map<String, dynamic>.from(p['registration'] as Map),
          )!,
        );
      default:
        return null;
    }
  }
}

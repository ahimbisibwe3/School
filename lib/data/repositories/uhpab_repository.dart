import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/admission_number.dart';
import '../models/pending_action.dart';
import '../models/uhpab.dart';
import '../services/storage_service.dart';
import '../services/verification_gate.dart';
import '../services/connectivity_guard.dart';

part 'uhpab_repository_doc.dart';
part 'uhpab_repository_set.dart';

/// Staff access to UHPAB results; students use UhpabService.
class UhpabRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final StorageService _storage = StorageService();

  static String pathOf(String admissionNumber, UhpabDocument document) =>
      'uhpab/${AdmissionNumber.bioKey(admissionNumber)}/${document.id}/${document.name}';

  static const _gate = VerificationGate();

  Future<void> _hold(
    PendingType type,
    String admissionNumber,
    String what,
    Map<String, Object?> details,
  ) =>
      _gate.hold(
        type,
        target: 'uhpab_results',
        summary: '${type.label}: $what for $admissionNumber',
        payload: () => {'admissionNumber': admissionNumber, ...details},
      );

  /// Uploads [file] and lists it as a draft.
  Future<void> addDocument(
    String admissionNumber,
    File file,
    String fileName,
  ) async {
    final document = UhpabDocument(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: UhpabDocument.safeName(fileName),
      title: fileName,
    );
    await _storage.uploadFile(file: file, storagePath: pathOf(admissionNumber, document));
    try {
      await saveDocument(admissionNumber, document);
    } on AppFailure {
      // Not listed, so nothing would ever show or remove the file.
      await _storage.deleteFile(pathOf(admissionNumber, document)).catchError((_) {});
      rethrow;
    }
  }

  /// Unlists first, so a failure can never leave a listed file missing.
  Future<void> deleteDocument(String admissionNumber, UhpabDocument document) async {
    await _hold(PendingType.uhpabFileDelete, admissionNumber, document.title, {
      'id': document.id,
      'document': document.toMap(),
    });
    await _set(admissionNumber, 'documents', document.id, FieldValue.delete());
    await _storage.deleteFile(pathOf(admissionNumber, document));
  }
}

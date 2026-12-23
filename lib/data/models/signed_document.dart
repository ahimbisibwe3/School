import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/initials.dart';

part 'signed_document_status.dart';
part 'signed_document_signature.dart';
part 'signed_document_stamp.dart';

/// A result slip or transcript kept so that it can be signed.
class SignedDocument {
  final String id;

  /// `result_slip` or `transcript`.
  final String kind;
  final String admissionNumber;
  final String studentName;
  final String title;

  /// The document as text; see `ResultDocumentJson`.
  final String content;
  final SignedDocumentStatus status;
  final String createdBy;
  final String? signerUid;
  final String? signerName;
  final List<DocumentSignature> signatures;

  /// Who last wrote the wording (typed signature), and the boss's mark once
  /// the boss has verified it. Documents kept before these existed have none.
  final DocumentStamp? preparedBy;
  final DocumentStamp? verifiedBy;
  final String? returnReason;
  final DateTime? updatedAt;
  final DateTime? releasedAt;

  const SignedDocument({
    required this.id,
    required this.kind,
    required this.admissionNumber,
    required this.studentName,
    required this.title,
    required this.content,
    required this.status,
    required this.createdBy,
    this.signerUid,
    this.signerName,
    this.signatures = const [],
    this.preparedBy,
    this.verifiedBy,
    this.returnReason,
    this.updatedAt,
    this.releasedAt,
  });

  factory SignedDocument.fromMap(String id, Map<String, dynamic> map) =>
      SignedDocument(
        id: id,
        kind: map['kind'] as String? ?? 'result_slip',
        admissionNumber: map['admissionNumber'] as String? ?? '',
        studentName: map['studentName'] as String? ?? '',
        title: map['title'] as String? ?? '',
        content: map['content'] as String? ?? '{}',
        status: SignedDocumentStatus.fromWire(map['status']),
        createdBy: map['createdBy'] as String? ?? '',
        signerUid: map['signerUid'] as String?,
        signerName: map['signerName'] as String?,
        signatures: [
          for (final s in (map['signatures'] as List?) ?? const [])
            if (s is Map<String, dynamic>) DocumentSignature.fromMap(s),
        ],
        preparedBy: DocumentStamp.fromMap(map['preparedBy']),
        verifiedBy: DocumentStamp.fromMap(map['verifiedBy']),
        returnReason: map['returnReason'] as String?,
        updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
        releasedAt: (map['releasedAt'] as Timestamp?)?.toDate(),
      );

  bool signedBy(String uid) => signatures.any((s) => s.uid == uid);

  /// The Registrar has signed, and so has the chosen signer if there is one.
  /// The rules check the same before release.
  bool isFullySigned(String registrarUid) =>
      signedBy(registrarUid) &&
      (signerUid == null || signedBy(signerUid!)) &&
      signatures.length == (signerUid == null ? 1 : 2);

  bool get isReleased => status == SignedDocumentStatus.released;
}

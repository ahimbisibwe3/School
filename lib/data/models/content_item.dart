import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/content_types.dart';

part 'content_item_is_owned_by.dart';

/// One uploaded file. Files accumulate; [isArchived] is manual only. Never
/// auto-archive on a new upload.
class ContentItem {
  final String id;
  final String subjectId;
  final String category; // free text chosen by the uploading tutor
  final String uploadedByTutorId;
  final String fileName;
  final String fileUrl; // Firebase Storage download URL
  final String storagePath; // Firebase Storage object path (for delete/download)
  final String fileExtension;
  final int fileSizeBytes;
  final bool isArchived;
  final String? description;
  final DateTime uploadedAt;

  /// The subject topic this file belongs to, if the subject has topics.
  final String? topic;

  /// True while the school holds the file because its tutor left.
  final bool heldBySchool;

  /// Who uploaded a file that is held, or was before being handed over.
  final String? formerTutorName;

  const ContentItem({
    required this.id,
    required this.subjectId,
    required this.category,
    required this.uploadedByTutorId,
    required this.fileName,
    required this.fileUrl,
    required this.storagePath,
    required this.fileExtension,
    required this.fileSizeBytes,
    required this.isArchived,
    this.description,
    required this.uploadedAt,
    this.topic,
    this.heldBySchool = false,
    this.formerTutorName,
  });

  factory ContentItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return ContentItem(
      id: doc.id,
      subjectId: data['subjectId'] as String,
      // Older files only have contentTypeId until the migration runs.
      category: (data['category'] as String?)?.trim().isNotEmpty == true
          ? (data['category'] as String).trim()
          : kUncategorised,
      uploadedByTutorId: data['uploadedByTutorId'] as String,
      fileName: data['fileName'] as String,
      fileUrl: data['fileUrl'] as String,
      storagePath: data['storagePath'] as String,
      fileExtension: data['fileExtension'] as String,
      fileSizeBytes: data['fileSizeBytes'] as int,
      isArchived: data['isArchived'] as bool? ?? false,
      description: data['description'] as String?,
      uploadedAt: (data['uploadedAt'] as Timestamp).toDate(),
      topic: data['topic'] as String?,
      heldBySchool: data['heldBySchool'] == true,
      formerTutorName: data['formerTutorName'] as String?,
    );
  }
}

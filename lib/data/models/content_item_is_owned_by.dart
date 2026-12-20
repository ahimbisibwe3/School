part of 'content_item.dart';

extension ContentItemIsOwnedBy on ContentItem {
  /// True when [tutorId] uploaded this file and the school does not hold it.
  /// Only then may that tutor archive or delete it (the rules say the same).
  bool isOwnedBy(String? tutorId) =>
      tutorId != null && uploadedByTutorId == tutorId && !heldBySchool;

  ContentItem copyWith({
    bool? isArchived,
    String? description,
  }) {
    return ContentItem(
      id: id,
      subjectId: subjectId,
      category: category,
      uploadedByTutorId: uploadedByTutorId,
      fileName: fileName,
      fileUrl: fileUrl,
      storagePath: storagePath,
      fileExtension: fileExtension,
      fileSizeBytes: fileSizeBytes,
      isArchived: isArchived ?? this.isArchived,
      description: description ?? this.description,
      uploadedAt: uploadedAt,
      topic: topic,
      heldBySchool: heldBySchool,
      formerTutorName: formerTutorName,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'subjectId': subjectId,
      'category': category,
      'uploadedByTutorId': uploadedByTutorId,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'storagePath': storagePath,
      'fileExtension': fileExtension,
      'fileSizeBytes': fileSizeBytes,
      'isArchived': isArchived,
      'description': description,
      'uploadedAt': Timestamp.fromDate(uploadedAt),
      if (topic != null) 'topic': topic,
    };
  }
}

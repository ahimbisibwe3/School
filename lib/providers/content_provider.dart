import 'dart:io';
import 'package:flutter/foundation.dart';
import '../data/repositories/content_repository.dart';
import '../data/models/content_item.dart';
import '../core/errors/app_failure.dart';

part 'content_provider_upload.dart';

/// Upload with progress state for the UI.
class ContentProvider extends ChangeNotifier {
  final ContentRepository _repository;

  ContentProvider({ContentRepository? repository})
      : _repository = repository ?? ContentRepository();

  bool _isUploading = false;
  double _uploadProgress = 0.0;
  AppFailure? _lastError;

  bool get isUploading => _isUploading;
  double get uploadProgress => _uploadProgress;
  AppFailure? get lastError => _lastError;

  Stream<List<ContentItem>> watchMainList(String subjectId) {
    return _repository.watchMainList(subjectId);
  }

  Stream<List<ContentItem>> watchArchive(String subjectId) {
    return _repository.watchArchive(subjectId);
  }

  Future<List<String>> categoriesUsedBy(String tutorId) {
    return _repository.categoriesUsedBy(tutorId);
  }

  /// Manual archive only.
  Future<void> archiveItem(String contentItemId) {
    return _repository.archiveItem(contentItemId);
  }

  Future<void> unarchiveItem(String contentItemId) {
    return _repository.unarchiveItem(contentItemId);
  }

  Future<void> updateDescription({
    required String contentItemId,
    required String description,
  }) {
    return _repository.updateDescription(
      contentItemId: contentItemId,
      description: description,
    );
  }

  Future<void> updateCategory({
    required String contentItemId,
    required String category,
  }) {
    return _repository.updateCategory(
      contentItemId: contentItemId,
      category: category,
    );
  }

  Future<void> deleteItem({
    required String contentItemId,
    required String storagePath,
  }) {
    return _repository.deleteItem(
      contentItemId: contentItemId,
      storagePath: storagePath,
    );
  }
}

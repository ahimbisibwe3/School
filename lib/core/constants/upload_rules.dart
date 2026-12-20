/// Allowed uploads: image, PDF, Excel, Word. No audio or video.
class UploadRules {
  UploadRules._(); // static-only, never instantiated

  /// 95 MB cap (Cloudflare limit is 100); keep in step with
  /// worker/src/index.js.
  static const int maxFileSizeBytes = 95 * 1024 * 1024;

  static const List<String> allowedExtensions = [
    // Images
    'jpg', 'jpeg', 'png', 'heic',
    // Documents
    'pdf', 'doc', 'docx', 'xls', 'xlsx',
  ];

  static bool isExtensionAllowed(String extension) {
    return allowedExtensions.contains(extension.toLowerCase().replaceAll('.', ''));
  }

  static bool isWithinSizeLimit(int sizeInBytes) {
    return sizeInBytes <= maxFileSizeBytes;
  }

  /// Human-readable cap for display in upload-rejection messages.
  static const String maxFileSizeLabel = '95 MB';
}

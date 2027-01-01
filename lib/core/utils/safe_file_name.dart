/// Cross-platform safe file name (Windows is stricter).
String safeFileName(String name) {
  var cleaned = name.replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_').trim();
  cleaned = cleaned.replaceAll(RegExp(r'[. ]+$'), '');
  if (cleaned.isEmpty) return 'file';

  const reserved = {
    'CON', 'PRN', 'AUX', 'NUL',
    'COM1', 'COM2', 'COM3', 'COM4', 'COM5', 'COM6', 'COM7', 'COM8', 'COM9',
    'LPT1', 'LPT2', 'LPT3', 'LPT4', 'LPT5', 'LPT6', 'LPT7', 'LPT8', 'LPT9',
  };
  final dot = cleaned.indexOf('.');
  final stem = dot == -1 ? cleaned : cleaned.substring(0, dot);
  if (reserved.contains(stem.toUpperCase())) cleaned = '_$cleaned';
  return cleaned;
}

/// Cleans only the file-name part of [localPath].
String safeLocalPath(String localPath) {
  final cut = localPath.lastIndexOf(RegExp(r'[/\\]'));
  if (cut == -1) return safeFileName(localPath);
  return localPath.substring(0, cut + 1) +
      safeFileName(localPath.substring(cut + 1));
}

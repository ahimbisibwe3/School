part of 'local_data_cleaner.dart';

Future<void> _deleteDownloadedFiles() async {
  for (final getDir in [
    getApplicationDocumentsDirectory,
    getTemporaryDirectory,
  ]) {
    try {
      final dir = await getDir();
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
  }
}

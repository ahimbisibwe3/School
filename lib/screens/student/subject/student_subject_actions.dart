part of 'student_subject_screen.dart';

extension _StudentSubjectActions on _StudentSubjectScreenState {
  Future<void> _downloadAndOpen(ContentItem item) async {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppColors.primary),
                SizedBox(height: 16),
                Text('Downloading…'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final dir = await getApplicationDocumentsDirectory();
      final localPath = '${dir.path}/${item.fileName}';
      final file = await _storageService.downloadForOffline(
        storagePath: item.storagePath,
        localPath: localPath,
      );

      if (!mounted) return;
      Navigator.of(context).pop();

      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.message.isNotEmpty
                  ? result.message
                  : 'Could not open the file.',
            ),
          ),
        );
      }
    } on AppFailure catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Download failed: $e')),
      );
    }
  }
}

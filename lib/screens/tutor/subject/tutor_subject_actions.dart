part of 'tutor_subject_screen.dart';

extension _TutorSubjectActions on _TutorSubjectScreenState {
  Subject? _resolveSubject() {
    final extra = GoRouterState.of(context).extra;
    if (extra is Subject) return extra;
    return null;
  }

  Future<void> _downloadAndOpen(ContentItem item) async {
    // Blocking spinner: large files are slow.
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
      Navigator.of(context).pop(); // dismiss download dialog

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
      Navigator.of(context).pop(); // dismiss download dialog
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

  Future<void> _archive(String contentItemId) async {
    try {
      await context.read<ContentProvider>().archiveItem(contentItemId);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Archived.')));
    } on AppFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }
}

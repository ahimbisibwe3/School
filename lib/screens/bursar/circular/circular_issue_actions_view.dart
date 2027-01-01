part of 'circular_issue_screen.dart';

extension _CircularIssueActionsView on _CircularIssueScreenState {
  /// Opens what the student holds, to read or print.
  Future<void> _view(StudentFee fee, CircularIssue issue) async {
    try {
      final file = issue.file;
      final logo = await rootBundle.load('assets/images/school_logo.jpg');
      SchoolBio? school;
      try {
        school = await SchoolRepository().fetchBio();
      } on AppFailure {
        // The letterhead falls back to the plain name.
      }
      final bytes = file != null
          ? await _files.download(file)
          : circularIssuePdf(
              issue,
              fee.name,
              logo: logo.buffer.asUint8List(
                logo.offsetInBytes,
                logo.lengthInBytes,
              ),
              school: school,
            );
      if (!mounted) return;
      await openToPrint(
        context,
        file?.name ?? 'circular_${issue.id}.pdf',
        bytes,
      );
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }
}

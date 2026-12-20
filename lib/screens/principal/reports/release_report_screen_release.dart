part of 'release_report_screen.dart';

extension _ReportRelease on _ReleaseReportScreenState {
  List<Widget> _releaseSection(
    Map<String, int> figures,
    List<DirectorReport> existing,
    List<DirectorReport> mine,
  ) {
    return [
      TextField(
        controller: _note,
        maxLength: 2000,
        maxLines: 5,
        decoration: const InputDecoration(
          labelText: 'Note to the Directors',
          alignLabelWithHint: true,
        ),
      ),
      const SizedBox(height: 8),
      FilledButton(
        onPressed:
            _busy ? null : () => _release(figures, existing),
        child: Text(
          mine.isEmpty
              ? 'Release to Directors'
              : 'Release version ${mine.first.version + 1}',
        ),
      ),
      if (mine.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(
          'Already released for $_period: '
          'version ${mine.first.version} '
          'by ${mine.first.releasedByName}.',
        ),
      ],
    ];
  }
}

part of 'release_report_screen.dart';

extension _ReportRelease on _ReleaseReportScreenState {
  List<Widget> _releaseSection(
    List<DirectorReport> existing,
    List<DirectorReport> mine,
  ) {
    return [
      Text(
        'Comments to the Directors',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      for (var i = 0; i < _comments.length; i++)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _comments[i],
                maxLength: 500,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Comment ${i + 1}',
                  alignLabelWithHint: true,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Remove this comment',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _removeComment(i),
            ),
          ],
        ),
      TextButton.icon(
        onPressed: _comments.length >= 10 ? null : _addComment,
        icon: const Icon(Icons.add),
        label: const Text('Add a comment'),
      ),
      const SizedBox(height: 8),
      FilledButton(
        onPressed:
            _busy ? null : () => _release(existing),
        child: Text(
          mine.isEmpty
              ? 'Release to Directors'
              : 'Release version ${mine.first.version + 1}',
        ),
      ),
      if (mine.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(
          'Already released for ${_period.text.trim()}: '
          'version ${mine.first.version} '
          'by ${mine.first.releasedByName}.',
        ),
      ],
    ];
  }
}

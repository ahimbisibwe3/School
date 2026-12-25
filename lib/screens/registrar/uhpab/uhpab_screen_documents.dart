// ignore_for_file: invalid_use_of_protected_member

part of 'uhpab_screen.dart';

extension _UhpabDocuments on _UhpabScreenState {
  List<Widget> _documentRows(
    BuildContext context,
    UhpabResults results,
    TextStyle? headings,
  ) {
    return [
      Text('Documents', style: headings),
      if (results.documents.isEmpty) const Text('No documents.'),
      for (final document in results.documents)
        Card(
          child: ListTile(
            leading: const AppIcon(AppIcons.pageFacingUp),
            title: Text(document.title),
            subtitle: Text(document.published ? 'Published' : 'Draft'),
            onTap: () => openResultDocument(context, _admissionNumber, document),
            trailing: _canEdit
                ? PopupMenuButton<String>(
                    enabled: !_busy,
                    onSelected: (a) => _documentAction(a, document),
                    itemBuilder: (_) => _menu(document.published),
                  )
                : null,
          ),
        ),
      if (_canEdit) ...[
        OutlinedButton.icon(
          onPressed: _busy ? null : _upload,
          icon: const Icon(Icons.upload_file),
          label: const Text('Upload a document'),
        ),
        const SizedBox(height: 24),
        TextButton.icon(
          onPressed: _busy ? null : _postPublicly,
          icon: const AppIcon(AppIcons.advertising),
          label: const Text('Post results publicly'),
        ),
      ],
    ];
  }
}

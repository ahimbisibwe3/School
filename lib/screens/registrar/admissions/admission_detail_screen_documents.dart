part of 'admission_detail_screen.dart';

extension _AdmissionDocuments on _AdmissionDetailScreenState {
  List<Widget> _documentList() {
    return [
      _heading('Documents'),
      if (_loading) const LinearProgressIndicator(),
      for (final document in _documents)
        ListTile(
          leading: Icon(document.file == 'payment'
              ? Icons.receipt_long
              : Icons.description),
          title: Text(document.file == 'payment'
              ? 'Payment screenshot: ${document.name}'
              : document.name),
          trailing: _saving == document.file
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : IconButton(
                  icon: const Icon(Icons.download),
                  tooltip: 'Save',
                  onPressed:
                      _saving == null ? () => _save(document) : null,
                ),
        ),
      if (_error != null) ...[
        AppInlineError(failure: _error!),
        TextButton(onPressed: _load, child: const Text('Try again')),
      ],
    ];
  }
}

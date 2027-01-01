// ignore_for_file: invalid_use_of_protected_member

part of 'public_compose_screen.dart';

extension _PublicComposeExtraChildren on _PublicComposeScreenState {
  List<Widget> _attachmentChildren(BuildContext context) {
    return [
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: _submitting ? null : _pickFiles,
        icon: const AppIcon(AppIcons.paperclip),
        label: const Text('Add pictures or documents'),
      ),
      for (final f in _files)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: PublicPost.isPicture(f.name)
              ? Image.file(f.file,
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                  cacheWidth: 144)
              : const AppIcon(AppIcons.pageFacingUp),
          title: Text(f.name,
              maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Remove',
            onPressed: _submitting
                ? null
                : () => setState(() => _files.remove(f)),
          ),
        ),
      if (_fileError != null)
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 12),
          child: Text(
            _fileError!,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 12,
            ),
          ),
        ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _mediaController,
        keyboardType: TextInputType.url,
        decoration: const InputDecoration(
          labelText: 'Video or audio link (optional)',
          helperText: 'A link starting with https://',
          border: OutlineInputBorder(),
        ),
        validator: (v) {
          final value = (v ?? '').trim();
          if (value.isEmpty) return null;
          if (!value.startsWith('https://') || value.length > 500) {
            return 'Use a link starting with https://';
          }
          return null;
        },
      ),
    ];
  }

  List<Widget> _submitChildren(AuthProvider auth) {
    return [
      if (_uploading > 0) ...[
        const SizedBox(height: 16),
        Text('Uploading file $_uploading of ${_files.length}…'),
      ],
      if (_error != null) ...[
        const SizedBox(height: 16),
        AppInlineError(failure: _error!),
      ],
      const SizedBox(height: 24),
      ElevatedButton(
        onPressed: _submitting ? null : () => _submit(auth),
        child: _submitting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Text('Publish'),
      ),
    ];
  }
}

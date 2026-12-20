// ignore_for_file: invalid_use_of_protected_member
part of 'student_number_format_screen.dart';

extension _NumberFormatFields on _StudentNumberFormatScreenState {
  List<Widget> _formatFields() {
    return [
      for (var i = 0; i < _fields.length; i++)
        TextFormField(
          key: ObjectKey(_fields[i]),
          controller: _fields[i],
          textCapitalization: TextCapitalization.characters,
          autocorrect: false,
          onChanged: (_) => setState(() => _note = null),
          validator: (v) => (v ?? '').trim().isEmpty
              ? null
              : StudentNumber.formatError(v!),
          decoration: InputDecoration(
            labelText: 'Format ${i + 1}',
            suffixIcon: _fields.length == 1
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Remove',
                    onPressed: () {
                      final removed = _fields[i];
                      setState(() => _fields.removeAt(i));
                      // The field still uses it until rebuilt.
                      WidgetsBinding.instance
                          .addPostFrameCallback(
                        (_) => removed.dispose(),
                      );
                    },
                  ),
          ),
        ),
      if (_fields.length < StudentNumber.maxFormats)
        TextButton.icon(
          onPressed: () => setState(
            () => _fields.add(TextEditingController()),
          ),
          icon: const Icon(Icons.add),
          label: const Text('Add another format'),
        ),
    ];
  }
}

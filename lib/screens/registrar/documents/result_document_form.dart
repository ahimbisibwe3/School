// ignore_for_file: invalid_use_of_protected_member

part of 'result_document_screen.dart';

extension _ResultDocumentForm on _ResultDocumentScreenState {
  Widget _field(
    String label,
    String value,
    void Function(String) onChanged, {
    int? maxLength,
  }) =>
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: TextFormField(
          initialValue: value,
          decoration: InputDecoration(labelText: label),
          minLines: 1,
          maxLines: 3,
          maxLength: maxLength,
          onChanged: (text) => _change(() => onChanged(text)),
        ),
      );
}

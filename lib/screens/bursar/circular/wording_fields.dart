import 'package:material_ui/material_ui.dart';

import 'wording_form.dart';

/// The wording and payment boxes, read-only once published.
class WordingFields extends StatelessWidget {
  final WordingForm form;
  final bool editable;
  final VoidCallback onChanged;

  const WordingFields({
    super.key,
    required this.form,
    required this.editable,
    required this.onChanged,
  });

  Widget _box(TextEditingController c, String label, {int lines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextField(
          controller: c,
          enabled: editable,
          minLines: lines,
          maxLines: lines,
          decoration: InputDecoration(labelText: label),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _box(form.title, 'Title'),
        _box(form.intro, 'Opening wording', lines: 3),
        _box(form.closing, 'Closing wording', lines: 3),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Pay through School Pay codes'),
          value: form.schoolPay,
          onChanged: editable
              ? (v) {
                  form.schoolPay = v;
                  onChanged();
                }
              : null,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('No cash at the Bursar\u2019s office'),
          value: form.noCash,
          onChanged: editable
              ? (v) {
                  form.noCash = v;
                  onChanged();
                }
              : null,
        ),
        _box(form.bankName, 'Bank'),
        _box(form.accountName, 'Account name'),
        _box(form.accountNumber, 'Account number'),
      ],
    );
  }
}

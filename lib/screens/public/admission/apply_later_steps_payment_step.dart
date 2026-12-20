// ignore_for_file: invalid_use_of_protected_member
part of 'apply_screen.dart';

extension _ApplyLaterStepsPaymentStep on _ApplyScreenState {
  List<Widget> _paymentStep() => [
        _heading('Application fee: UGX ${_payment!.amount} (not refundable)'),
        for (final to in _payment!.methods)
          Card(
            child: ListTile(
              title: Text(methodLabel(to.method)),
              subtitle: SelectableText('${to.number}\n${to.name}'),
            ),
          ),
        if (_payment!.methods.isNotEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Send the money first, then enter the details from the message '
              'you receive.',
            ),
          ),
        Wrap(
          spacing: 8,
          children: [
            for (final method in {
              for (final to in _payment!.methods) to.method,
              'school',
            })
              ChoiceChip(
                label: Text(
                  method == 'school' ? 'Pay at the school' : methodLabel(method),
                ),
                selected: _form.payMethod == method,
                onSelected: (_) => setState(() => _form.payMethod = method),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_form.payMethod != 'school') ...[
          _field(_form.payerPhone, 'Number you paid from',
              type: TextInputType.phone),
          _field(_form.transactionId, 'Transaction ID'),
          const SizedBox(height: 4),
          const Text(
            'Attach a screenshot of the payment message you received '
            '(JPG or PNG, 3 MB at most).',
          ),
          if (_form.paymentProof != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.image),
              title: Text(_form.paymentProof!.name),
              trailing: IconButton(
                icon: const Icon(Icons.delete),
                tooltip: 'Remove',
                onPressed: () => setState(() => _form.paymentProof = null),
              ),
            ),
          OutlinedButton.icon(
            onPressed: _pickProof,
            icon: const Icon(Icons.add_photo_alternate),
            label: Text(_form.paymentProof == null
                ? 'Attach payment screenshot'
                : 'Change screenshot'),
          ),
        ],
        CheckboxListTile(
          value: _form.consent,
          onChanged: (on) => setState(() => _form.consent = on == true),
          title: const Text(
            'I agree to the school keeping these details and documents to '
            'consider my application.',
          ),
        ),
      ];
}

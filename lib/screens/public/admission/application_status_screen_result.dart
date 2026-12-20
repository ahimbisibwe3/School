// ignore_for_file: invalid_use_of_protected_member
part of 'application_status_screen.dart';

extension _ApplicationStatusScreenStateResult on _ApplicationStatusScreenState {
  List<Widget> _result(ApplicationState state) => [
        const Divider(height: 32),
        Text(state.paymentLabel,
            style: Theme.of(context).textTheme.titleMedium),
        if (state.paymentReason.isNotEmpty) Text(state.paymentReason),
        ..._decision(state),
        ApplicantProgress(
          state: state,
          notifyOn: _notifyOn,
          onNotify: _busy ? null : _notifyMe,
        ),
        const SizedBox(height: 8),
        Text(intakeTitle(state.intake)),
        for (var i = 0; i < state.programmes.length; i++)
          Text('${i + 1}. ${programmeLabel(state.programmes[i])}'),
        const SizedBox(height: 16),
        ..._copyButtons(state),
        if (state.receipt != null)
          ElevatedButton.icon(
            onPressed: () => _downloadReceipt(state.receipt!),
            icon: const Icon(Icons.download),
            label: const Text('Download receipt (PDF)'),
          )
        else ...[
          const Text('Paid by mobile money? Send or correct the details.'),
          Wrap(
            spacing: 8,
            children: [
              for (final method in const ['mtn', 'airtel'])
                ChoiceChip(
                  label: Text(methodLabel(method)),
                  selected: _method == method,
                  onSelected: (_) => setState(() => _method = method),
                ),
            ],
          ),
          AppTextField(
            controller: _payer,
            label: 'Number you paid from',
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 12),
          AppTextField(controller: _transaction, label: 'Transaction ID'),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _pickProof,
            icon: const Icon(Icons.add_photo_alternate),
            label: Text(_proof == null
                ? 'Attach payment screenshot'
                : 'Screenshot: ${_proof!.name}'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _busy ? null : _sendPayment,
            child: const Text('Send payment details'),
          ),
        ],
      ];
}

part of 'admission_detail_screen.dart';

extension _AdmissionDecisionButtons on _AdmissionDetailScreenState {
  List<Widget> _decisionButtons(AdmissionRecord r) {
    return [
      if (r.admittedNumber.isEmpty)
        Wrap(
          spacing: 8,
          children: [
            if (_stage != 'contacted' && _stage != 'rejected')
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _decide('contacted'),
                icon: const Icon(Icons.phone_callback),
                label: const Text('Mark contacted'),
              ),
            if (_stage != 'rejected')
              OutlinedButton.icon(
                onPressed: _busy ? null : _reject,
                icon: const AppIcon(AppIcons.prohibited),
                label: const Text('Reject'),
              ),
            if (_stage != 'new')
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _decide('new'),
                icon: const Icon(Icons.undo),
                label: Text(_stage == 'rejected' ? 'Reopen' : 'Back to new'),
              ),
          ],
        ),
      if (r.admittedNumber.isEmpty && _stage != 'rejected')
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: ElevatedButton.icon(
            // The photo goes with the student, so wait for it. Admission
            // opens once the interview is passed.
            onPressed:
                _loading || _interview != 'passed' ? null : _admit,
            icon: const AppIcon(AppIcons.studentAdd),
            label: const Text('Admit as student'),
          ),
        ),
    ];
  }
}

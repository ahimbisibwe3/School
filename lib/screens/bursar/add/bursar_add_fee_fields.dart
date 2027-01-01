// ignore_for_file: invalid_use_of_protected_member

part of 'bursar_add_fee_screen.dart';

extension _BursarAddFeeFields on _BursarAddFeeScreenState {
  List<Widget> _formFields() {
    return [
      AppTextField(
        controller: _admissionNumber,
        focusNode: _numberFocus,
        label: 'Admission number (leave empty if not yet given)',
        validator: (v) =>
            (v ?? '').trim().isEmpty ? null : AdmissionNumber.basicError(v!),
      ),
      if (_lookupNote != null) Text(_lookupNote!),
      ..._profileCard(context),
      const SizedBox(height: 12),
      AppTextField(
        controller: _name,
        label: 'Full name',
        validator: (v) {
          final length = (v ?? '').trim().length;
          return length < 2 || length > 100 ? 'Enter the full name' : null;
        },
      ),
      const SizedBox(height: 12),
      AcademicStructurePicker(
        key: ValueKey(_pickerVersion),
        initialTrack: _track,
        initialYear: _year,
        initialSemester: _semester,
        onChanged: (track, year, semester) {
          _track = track;
          _year = year;
          _semester = semester;
          setState(() {});
          _fillTuition();
        },
      ),
      const SizedBox(height: 12),
      AppTextField(
        controller: _number,
        label: 'Payment code',
        validator: (v) => StudentFee.numberError(v ?? ''),
      ),
      const SizedBox(height: 12),
      AppTextField(
        controller: _tuition,
        label: 'Semester tuition (UGX)',
        keyboardType: TextInputType.number,
        validator: (v) => (parseUgx(v ?? '') ?? 0) > 0
            ? null
            : 'Enter the tuition in shillings',
      ),
      // Letters are for Year 1 Semester 1 only.
      if (_year == 1 && _semester == 1 && _letterTuition != null)
        ValueListenableBuilder(
          valueListenable: _tuition,
          builder: (context, value, _) {
            final typed = parseUgx(value.text);
            if (typed == null || typed == _letterTuition) {
              return const SizedBox.shrink();
            }
            // The class amount is what the field was filled with, so when it
            // differs from the letter the Bursar is told both.
            final classAmount = parseUgx(_filled);
            final differs = classAmount != null && classAmount != _letterTuition;
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'The admission letter says ${formatUgx(_letterTuition!)}'
                '${differs ? ', but the class tuition is now ${formatUgx(classAmount)}' : ''}. '
                'Check which amount this student should pay.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            );
          },
        ),
      ..._broughtForward(),
      if (_error != null) AppInlineError(failure: _error!),
      const SizedBox(height: 20),
      FilledButton(onPressed: _busy ? null : _save, child: const Text('Save')),
    ];
  }

  List<Widget> _broughtForward() {
    final earlier = owingBefore(_records ?? const [], _year, _semester);
    return [
      if (!_known) ...[
        const SizedBox(height: 12),
        AppTextField(
          controller: _brought,
          label: 'Brought forward from before (UGX, optional)',
          keyboardType: TextInputType.number,
          validator: (v) => (v ?? '').trim().isEmpty ||
                  (parseUgx(v!) ?? 0) > 0
              ? null
              : 'Enter an amount in shillings, or leave empty',
        ),
        TextButton(
          onPressed: _busy ? null : _loadBalance,
          child: const Text('Fetch balance from the circular'),
        ),
      ],
      if (earlier.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(
          'Still owing from earlier (pay these on their own records): '
          '${[
            for (final f in earlier)
              'Y${f.year} S${f.semester} ${formatUgx(f.balance)}'
          ].join(', ')}',
        ),
      ],
    ];
  }
}

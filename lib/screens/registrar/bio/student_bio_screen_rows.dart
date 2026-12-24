// ignore_for_file: invalid_use_of_protected_member

part of 'student_bio_screen.dart';

extension _StudentBioRows on _StudentBioScreenState {
  List<Widget> _bioRows(BuildContext context, bool canEdit) {
    return [
      Text(widget.label, style: Theme.of(context).textTheme.titleMedium),
      if (canEdit && StaffAccess.of(context).isRegistrarDuty)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _findingApplication ? null : _openApplication,
            icon: const Icon(Icons.description_outlined),
            label: const Text('Admission application and documents'),
          ),
        ),
      StudentContactCard(
        sharedKey: widget.bioKey,
        name: widget.label,
        office: _myOffice(context),
      ),
      if (!_loaded && _busy) const LinearProgressIndicator(),
      if (!_loaded && _error != null)
        OutlinedButton(
          onPressed: _busy ? null : _open,
          child: const Text('Try again'),
        ),
      if (_loaded && !canEdit)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text(
            'View only. The Registrar enters personal info.',
            style: TextStyle(fontSize: 12),
          ),
        ),
      if (_loaded) ...[
        const SizedBox(height: 16),
        OfficialPhoto(
          bioKey: widget.bioKey,
          name: widget.label,
          canEdit: canEdit && StaffAccess.of(context).isRegistrarDuty,
          pending: _photo,
          removed: _photoRemoved,
          onChanged: (bytes) => setState(() {
            _photo = bytes;
            _photoRemoved = bytes == null;
          }),
        ),
        const SizedBox(height: 16),
        AbsorbPointer(
          absorbing: !canEdit,
          child: DateField(
            controller: _fields['dateOfBirth']!,
            label: _StudentBioScreenState._labels['dateOfBirth']!,
          ),
        ),
        for (final f in StudentBioRepository.fields.skip(1)) ...[
          const SizedBox(height: 12),
          AbsorbPointer(
            absorbing: !canEdit,
            child: AppTextField(
              controller: _fields[f]!,
              label: _StudentBioScreenState._labels[f]!,
              validator: (v) =>
                  (v ?? '').length > 100 ? 'At most 100 characters' : null,
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (canEdit)
          FilledButton(
            onPressed: _busy ? null : _save,
            child: const Text('Save'),
          ),
      ],
      if (_error != null) AppInlineError(failure: _error!),
      if (_note != null) Text(_note!),
    ];
  }

  /// The office the viewer works in; the Principal has none and only views.
  Office? _myOffice(BuildContext context) {
    final access = StaffAccess.of(context);
    if (access.isRegistrarDuty) return Office.registrar;
    if (access.isBursarDuty) return Office.bursar;
    return null;
  }
}

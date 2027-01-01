// ignore_for_file: invalid_use_of_protected_member

part of 'apply_screen.dart';

/// Steps 1 and 2: programmes and personal details.
extension _ApplyFirstSteps on _ApplyScreenState {
  List<Widget> _programmeStep() => [
        _heading('Intake'),
        Wrap(
          spacing: 8,
          children: [
            for (final intake in _intakes!)
              ChoiceChip(
                label: Text(intakeTitle(intake.label)),
                selected: _form.intake == intake.id,
                onSelected: (_) => setState(() => _form.intake = intake.id),
              ),
          ],
        ),
        _heading('Programmes, in order of preference'),
        for (final track in kAllTracks)
          CheckboxListTile(
            value: _form.programmes.contains(track.type.name),
            title: Text(track.label),
            subtitle: Text(
              '${track.durationLabel}. ${entryRequirement(track.type)}',
            ),
            secondary: _form.programmes.contains(track.type.name)
                ? CircleAvatar(
                    radius: 14,
                    child: Text(
                      '${_form.programmes.indexOf(track.type.name) + 1}',
                    ),
                  )
                : null,
            onChanged: (on) => setState(() {
              if (on == true) {
                _form.programmes.add(track.type.name);
              } else {
                _form.programmes.remove(track.type.name);
              }
            }),
          ),
      ];

  List<Widget> _personalStep() => [
        _heading('Passport photo'),
        if (_form.photo != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Image.memory(_form.photo!, height: 120),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () async {
              final photo = await pickPhoto(context);
              if (photo != null && mounted) {
                setState(() => _form.photo = photo);
              }
            },
            icon: const AppIcon(AppIcons.camera),
            label: Text(_form.photo == null ? 'Add photo' : 'Change photo'),
          ),
        ),
        _field(_form.fullName, 'Full name (as on your academic documents)'),
        DropdownButtonFormField<String>(
          initialValue: _form.gender,
          decoration: const InputDecoration(labelText: 'Gender'),
          items: const [
            DropdownMenuItem(value: 'female', child: Text('Female')),
            DropdownMenuItem(value: 'male', child: Text('Male')),
          ],
          onChanged: (value) => _form.gender = value,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _pickBirthDate,
          icon: const AppIcon(AppIcons.birthdayCake),
          label: Text(_form.dateOfBirth == null
              ? 'Date of birth'
              : 'Date of birth: ${isoDate(_form.dateOfBirth!)}'),
        ),
        const SizedBox(height: 12),
        _field(_form.phone, 'Phone (WhatsApp or call)',
            type: TextInputType.phone),
        _field(_form.email, 'Email (optional)',
            type: TextInputType.emailAddress),
        _field(_form.nationalId, 'NIN or birth certificate number (optional)'),
        _heading('Parent or guardian'),
        _field(_form.sponsorName, 'Name'),
        _field(_form.sponsorPhone, 'Phone', type: TextInputType.phone),
      ];
}

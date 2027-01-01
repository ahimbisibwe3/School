// ignore_for_file: invalid_use_of_protected_member
part of 'school_bio_screen.dart';

extension _SchoolBioScreenStateForm on _SchoolBioScreenState {
  Widget _form() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: AppTextField(
              controller: _name,
              label: 'School name',
              validator: (v) {
                final length = (v ?? '').trim().length;
                return length < 2 || length > 150
                    ? 'Enter the school name'
                    : null;
              },
            ),
          ),
          _field(_motto, 'Motto', 200),
          _field(_address, 'Address', 300),
          _field(_phone, 'Phone', 60, keyboardType: TextInputType.phone),
          _field(_email, 'Email', 120,
              keyboardType: TextInputType.emailAddress),
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: AppTextField(
              controller: _year,
              label: 'Year founded',
              keyboardType: TextInputType.number,
              validator: (v) {
                final year = int.tryParse((v ?? '').trim());
                return year == null || year < 1800 || year > DateTime.now().year
                    ? 'Enter the year, for example 2005'
                    : null;
              },
            ),
          ),
          for (final entry in schoolCodeLabels.entries) ...[
            _field(_codes[entry.key]!, entry.value, 60),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${entry.value} verified'),
              value: _verified[entry.key] ?? false,
              onChanged: (v) => setState(() => _verified[entry.key] = v),
            ),
          ],
        ],
      );
}

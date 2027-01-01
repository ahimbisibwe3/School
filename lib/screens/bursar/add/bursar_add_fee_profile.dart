// ignore_for_file: invalid_use_of_protected_member

part of 'bursar_add_fee_screen.dart';

/// What the Bursar may see of a student from the Registrar: the admission
/// record (class, set, intake, status), bio data and contacts. Never results,
/// coursework, discipline or placements: the rules do not let the Bursar read
/// those, and nothing here asks for them.
extension _BursarAddFeeProfile on _BursarAddFeeScreenState {
  /// Reads bio and contacts for [number]. A read is kept in the device's
  /// offline store, so the same student opens again without a connection.
  Future<void> _loadProfile(String number) async {
    final normalized = AdmissionNumber.normalize(number);
    if (normalized.isEmpty) return;
    final key = AdmissionNumber.bioKey(normalized);
    try {
      final bio = await StudentBioRepository().load(key);
      final contact = await StudentContactRepository().load(key);
      if (!mounted) return;
      setState(() {
        _bio = bio;
        _contact = contact;
        _profileNote = null;
      });
      // Keep the Bursar's own copy up to date; not awaited, so it never
      // holds the form up (offline it waits on the device).
      BursarProfileRepository()
          .save(key, student: _student, bio: bio, contact: contact);
    } on AppFailure {
      // No connection and not read before: use the Bursar's own copy.
      final kept = await BursarProfileRepository().load(key);
      if (!mounted) return;
      if (kept == null) {
        setState(() => _profileNote =
            'Bio data is not available offline for this student yet. Open '
            'them once with a connection and it is kept on this phone.');
        return;
      }
      String text(String f) => kept[f] is String ? kept[f] as String : '';
      setState(() {
        _bio = {for (final f in BursarProfileRepository.bioFields) f: text(f)};
        _contact = StudentContact(
          phone: text('phone'),
          email: text('email'),
          guardianName: text('guardianName'),
          guardianPhone: text('guardianPhone'),
        );
        _profileNote = null;
      });
    }
  }

}

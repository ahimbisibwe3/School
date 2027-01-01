part of 'student_bio_repository.dart';

const _bioLabels = {
  'dateOfBirth': 'Date of birth',
  'district': 'Home district',
  'village': 'Village',
  'primarySchool': 'Primary school',
  'secondarySchool': 'Secondary school',
};

Map<String, String>? _bioCopyable(Map<String, dynamic>? data) {
    if (data == null) return null;
    final dateOfBirth = data['dateOfBirth'];
    if (dateOfBirth is! String ||
        !RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$').hasMatch(dateOfBirth)) {
      return null;
    }
    return {
      for (final f in StudentBioRepository.fields)
        if (data[f] is String) f: data[f] as String,
    };
}

extension StudentBioWrite on StudentBioRepository {
  /// The Bursar's edit: written at once, and the Registrar is told what
  /// changed (the same way contact details are shared).
  Future<void> _saveAsBursar(
    String key,
    Map<String, String> values,
    String uid,
  ) async {
    try {
      final before = await load(key);
      final changes = [
        for (final f in StudentBioRepository.fields)
          if (before[f] != values[f]!.trim())
            '${_bioLabels[f]}: ${before[f]!.isEmpty ? 'empty' : before[f]} -> '
                '${values[f]!.trim().isEmpty ? 'empty' : values[f]!.trim()}',
      ];
      if (changes.isEmpty) return;
      final summary = 'Bio data. ${changes.join('; ')}';
      final staff = (await _firestore.collection('staff').doc(uid).get()).data();
      final name = staff?['name'];
      final batch = _firestore.batch()
        ..set(
          _doc(key),
          {
            for (final f in StudentBioRepository.fields) f: values[f]!.trim(),
            'updatedBy': uid,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        )
        ..set(_firestore.collection('office_alerts').doc(), {
          'fromOffice': Office.bursar.name,
          'toOffice': Office.registrar.name,
          'key': key,
          'summary':
              summary.length > 300 ? summary.substring(0, 300) : summary,
          'by': uid,
          'byName': name is String && name.isNotEmpty ? name : 'Staff',
          'at': FieldValue.serverTimestamp(),
          'seen': false,
        });
      await batch.commit();
    } on FirebaseException {
      throw const FeeFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }

  Future<void> _writeBio(
    String key,
    Map<String, String> values,
    String uid,
    Uint8List? photo,
    bool removePhoto,
  ) async {
    try {
      await _doc(key).set({
        for (final f in StudentBioRepository.fields) f: values[f]!.trim(),
        if (photo != null) 'officialPhoto': Blob(photo),
        if (photo == null && removePhoto) 'officialPhoto': FieldValue.delete(),
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
        // Merged: without a photo change, the photo stays.
      }, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw FeeFailure(
        e.code == 'permission-denied'
            ? 'Not saved. Check the date of birth, and that you may edit bio data.'
            : 'Could not save. Check your connection and permissions.',
      );
    }
  }
}

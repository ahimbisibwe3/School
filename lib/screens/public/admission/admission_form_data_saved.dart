part of 'admission_form_data.dart';

extension AdmissionFormDataSaved on AdmissionFormData {
  Map<String, TextEditingController> get _saved => {
        'fullName': fullName,
        'phone': phone,
        'email': email,
        'nationalId': nationalId,
        'sponsorName': sponsorName,
        'sponsorPhone': sponsorPhone,
        'previousSchool': previousSchool,
        'indexNumber': indexNumber,
        'payerPhone': payerPhone,
        'transactionId': transactionId,
      };

  /// Whether anything worth keeping has been entered.
  bool get hasContent =>
      programmes.isNotEmpty ||
      gender != null ||
      dateOfBirth != null ||
      grades.isNotEmpty ||
      _saved.values.any((c) => c.text.trim().isNotEmpty);

  /// What is kept on the phone if the app is closed half way: the typed
  /// answers and choices. Not the photo, documents or screenshot (too large),
  /// and not the consent, which is given again when sending.
  Map<String, dynamic> toDraft() => {
        'intake': intake,
        'programmes': programmes,
        'gender': gender,
        'dateOfBirth': dateOfBirth == null ? null : isoDate(dateOfBirth!),
        'subjects': subjects,
        'grades': grades,
        'payMethod': payMethod,
        'text': {for (final e in _saved.entries) e.key: e.value.text},
      };

  /// Takes back a draft from [toDraft], ignoring anything unexpected in it.
  void restoreDraft(Map<String, dynamic> draft) {
    final known = {for (final t in kAllTracks) t.type.name};
    final picked = draft['programmes'];
    if (picked is List) {
      programmes
        ..clear()
        ..addAll(picked.whereType<String>().where(known.contains).toSet());
    }
    final id = draft['intake'];
    if (id is String) intake = id;
    final sex = draft['gender'];
    if (sex == 'female' || sex == 'male') gender = sex as String;
    final born = draft['dateOfBirth'];
    if (born is String) dateOfBirth = DateTime.tryParse(born);
    final names = draft['subjects'];
    if (names is List &&
        names.every((n) => n is String) &&
        kCoreSubjects.every(names.contains)) {
      subjects
        ..clear()
        ..addAll(names.cast<String>());
    }
    final marks = draft['grades'];
    if (marks is Map) {
      for (final subject in subjects) {
        final grade = marks[subject];
        if (grade is String && kGrades.contains(grade)) grades[subject] = grade;
      }
    }
    final method = draft['payMethod'];
    if (method == 'mtn' || method == 'airtel' || method == 'school') {
      payMethod = method as String;
    }
    final text = draft['text'];
    if (text is Map) {
      for (final e in _saved.entries) {
        final value = text[e.key];
        if (value is String) e.value.text = value;
      }
    }
  }
}

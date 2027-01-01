part of 'admission_form_data.dart';

extension AdmissionFormDataControllers on AdmissionFormData {
  List<TextEditingController> get _controllers => [
        fullName, phone, email, nationalId, sponsorName, sponsorPhone,
        previousSchool, indexNumber, newSubject, payerPhone, transactionId,
      ];

  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
  }

  PaymentClaim get payment => payMethod == 'school'
      ? const PaymentClaim.atSchool()
      : PaymentClaim.mobile(
          payMethod, payerPhone.text.trim(), transactionId.text.trim());

  /// What is wrong with [step] (0 to 3), or null.
  String? problem(int step) {
    switch (step) {
      case 0:
        if (intake == null) return 'Choose an intake.';
        if (programmes.isEmpty) return 'Choose at least one programme.';
      case 1:
        if (photo == null) return 'Add your passport photo.';
        if (fullName.text.trim().split(RegExp(r'\s+')).length < 2) {
          return 'Enter your full names.';
        }
        if (gender == null) return 'Choose your gender.';
        if (dateOfBirth == null) return 'Choose your date of birth.';
        if (!isValidPhone(phone.text)) return 'Check your phone number.';
        if (sponsorName.text.trim().length < 2) {
          return "Enter your parent or guardian's name.";
        }
        if (!isValidPhone(sponsorPhone.text)) {
          return "Check your parent or guardian's phone number.";
        }
      case 2:
        if (previousSchool.text.trim().length < 2) {
          return 'Enter your previous school.';
        }
        if (indexNumber.text.trim().length < 4) {
          return 'Enter your UNEB index number.';
        }
        for (final subject in subjects) {
          if (grades[subject] == null) return 'Choose a grade for $subject.';
        }
        if (documents.isEmpty) return 'Attach your academic documents.';
      case 3:
        if (payMethod != 'school') {
          if (!isValidPhone(payerPhone.text)) {
            return 'Check the number you paid from.';
          }
          if (!isValidTransactionId(transactionId.text)) {
            return 'Enter the transaction ID from your payment message.';
          }
          if (paymentProof == null) {
            return 'Attach a screenshot of your payment message.';
          }
        }
        if (!consent) return 'Agree to the school keeping these details.';
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'intake': intake,
        'programmes': programmes,
        'fullName': fullName.text.trim(),
        'gender': gender,
        'dateOfBirth': isoDate(dateOfBirth!),
        'phone': phone.text.trim(),
        'email': email.text.trim(),
        'nationalId': nationalId.text.trim(),
        'sponsorName': sponsorName.text.trim(),
        'sponsorPhone': sponsorPhone.text.trim(),
        'previousSchool': previousSchool.text.trim(),
        'indexNumber': indexNumber.text.trim(),
        'grades': [
          for (final s in subjects) {'subject': s, 'grade': grades[s]},
        ],
        'consent': consent,
      };
}

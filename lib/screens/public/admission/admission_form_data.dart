import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/academic_structure.dart';
import '../../../data/models/admission.dart';
import '../../../data/models/admission_copy.dart';

part 'admission_form_data_controllers.dart';
part 'admission_form_data_saved.dart';

typedef PickedDocument = ({String name, Uint8List bytes});

/// Everything typed into the four steps.
class AdmissionFormData {
  String? intake;
  final List<String> programmes = []; // in order of preference
  Uint8List? photo;
  String? gender;
  DateTime? dateOfBirth;
  final List<String> subjects = [...kCoreSubjects];
  final Map<String, String> grades = {};
  final List<PickedDocument> documents = [];
  bool consent = false;
  String payMethod = 'school';

  /// The screenshot of the payment message; needed for mobile money.
  PickedDocument? paymentProof;

  final fullName = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final nationalId = TextEditingController();
  final sponsorName = TextEditingController();
  final sponsorPhone = TextEditingController();
  final previousSchool = TextEditingController();
  final indexNumber = TextEditingController();
  final newSubject = TextEditingController();
  final payerPhone = TextEditingController();
  final transactionId = TextEditingController();

  /// Rows for the applicant's PDF copy.
  List<(String, String)> pdfRows(String reference) => applicationPdfRows(
        reference: reference,
        intake: intake!,
        programmes: programmes,
        fullName: fullName.text.trim(),
        gender: gender!,
        dateOfBirth: isoDate(dateOfBirth!),
        phone: phone.text.trim(),
        email: email.text.trim(),
        sponsorName: sponsorName.text.trim(),
        sponsorPhone: sponsorPhone.text.trim(),
        previousSchool: previousSchool.text.trim(),
        indexNumber: indexNumber.text.trim(),
        grades: [for (final s in subjects) (subject: s, grade: grades[s] ?? '')],
        documents: documents.length,
        method: payMethod,
        transactionId: payMethod == 'school'
            ? ''
            : transactionId.text.trim().toUpperCase(),
        note: notAReceipt,
      );
}

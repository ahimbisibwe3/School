import 'package:material_ui/material_ui.dart';

import '../../../data/models/circular.dart';

/// The boxes for the wording and payment details of a circular.
class WordingForm {
  final title = TextEditingController();
  final intro = TextEditingController();
  final closing = TextEditingController();
  final bankName = TextEditingController();
  final accountName = TextEditingController();
  final accountNumber = TextEditingController();
  bool schoolPay = true;
  bool noCash = true;

  CircularScope scope = CircularScope.schoolClass;
  String target = '';
  Map<String, bool> bio = {...Circular.defaultBio};
  List<String> hidden = [];

  void fill(Circular c) {
    scope = c.scope;
    target = c.target;
    bio = {...c.bio};
    hidden = [...c.hidden];
    title.text = c.title;
    // A new draft starts with the standard opening; one the Bursar has
    // written, or deliberately emptied while writing a closing, is kept.
    intro.text = c.isDraft && c.intro.trim().isEmpty && c.closing.trim().isEmpty
        ? Circular.defaultIntro
        : c.intro;
    closing.text = c.closing;
    bankName.text = c.payment.bankName;
    accountName.text = c.payment.accountName;
    accountNumber.text = c.payment.accountNumber;
    schoolPay = c.payment.schoolPay;
    noCash = c.payment.noCash;
  }

  Circular build(String semester) => Circular(
    semester: semester,
    scope: scope,
    target: target,
    bio: bio,
    hidden: hidden,
    title: title.text.trim(),
    intro: intro.text,
    closing: closing.text,
    payment: CircularPayment(
      schoolPay: schoolPay,
      noCash: noCash,
      bankName: bankName.text.trim(),
      accountName: accountName.text.trim(),
      accountNumber: accountNumber.text.trim(),
    ),
  );

  void dispose() {
    for (final c in [
      title,
      intro,
      closing,
      bankName,
      accountName,
      accountNumber,
    ]) {
      c.dispose();
    }
  }
}

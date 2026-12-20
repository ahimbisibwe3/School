part of 'circular_issue.dart';

/// What is wrong with a circular before it is given to a student.
extension CircularIssueCheck on CircularIssue {
  List<String> get problems => [
        if (!Circular.isSemesterId(semester))
          'Use the month the circular is for, like 2027-09.',
        if (!RegExp(r'^[A-Z0-9]{4,10}$').hasMatch(paymentNumber))
          'Enter the payment code (4 to 10 letters or digits).',
        if (classKey.isEmpty) 'Say which class the student is in.',
        if (kind == IssueKind.built && snapshot == null)
          'There is nothing to give the student.',
        if (kind == IssueKind.file) ..._fileProblems,
        if (corrections.length > CircularIssue.maxCorrections)
          'This circular has been corrected too many times. Ask the senior '
              'Bursar.',
      ];

  List<String> get _fileProblems {
    final f = file;
    if (f == null) return ['Choose the picture or file to give the student.'];
    final ext = f.name.contains('.') ? f.name.split('.').last.toLowerCase() : '';
    return [
      if (!IssuedFile.extensions.contains(ext))
        'Use a picture, a PDF or a Word file (jpg, png, heic, pdf, doc, docx).',
      if (f.size <= 0) 'The file is empty.',
      if (f.size > IssuedFile.maxBytes) 'The file is larger than 95 MB.',
      if (f.key != IssuedFile.keyFor(semester, paymentNumber, f.name))
        'The file is stored in the wrong place.',
    ];
  }
}

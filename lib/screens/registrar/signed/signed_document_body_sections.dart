part of 'signed_document_screen.dart';

extension _SignedDocumentSections on _SignedDocumentScreenState {
  List<Widget> _summary(SignedDocument d, TextTheme style) {
    return [
      Text('${d.studentName} (${d.admissionNumber})', style: style.titleMedium),
      const SizedBox(height: 4),
      Text('Status: ${d.status.label}'),
      if (d.signerName != null) Text('Second signer: ${d.signerName}'),
      if (d.status == SignedDocumentStatus.returned &&
          (d.returnReason ?? '').isNotEmpty) ...[
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.undo),
            title: const Text('Returned'),
            subtitle: Text(d.returnReason!),
          ),
        ),
      ],
      const SizedBox(height: 12),
      if (d.preparedBy != null)
        Text('Prepared by ${d.preparedBy!.line()} (typed signature)'),
      if (d.verifiedBy != null)
        Text('Verified by ${d.verifiedBy!.line()}'),
    ];
  }

  List<Widget> _signatureList(SignedDocument d, TextTheme style) {
    return [
      Text('Signatures', style: style.titleSmall),
      if (d.signatures.isEmpty) const Text('Nobody has signed yet.'),
      for (final s in d.signatures)
        Text('${s.printedName}, ${s.position}'
            '${s.signedAt == null ? '' : ', ${DateFormat('d MMM yyyy').format(s.signedAt!)}'}'
            '${s.type == null ? '' : ' (${s.type!.wire})'}'),
    ];
  }

  List<Widget> _documentPreview(ResultDocument document, TextTheme style) {
    return [
      Text(document.title, style: style.titleMedium),
      for (final detail in document.details)
        if (detail.value.trim().isNotEmpty)
          Text('${detail.label}: ${detail.value}'),
      for (final section in document.sections) ...[
        const SizedBox(height: 12),
        Text(section.heading, style: style.titleSmall),
        for (final r in section.rows)
          Text('${r.unit}: ${r.coursework} ${r.uhpab} ${r.grade} ${r.points}'
              .replaceAll(RegExp(r' +'), ' ')),
        if (section.summary.isNotEmpty) Text(section.summary),
      ],
    ];
  }
}

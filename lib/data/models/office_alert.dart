import 'package:cloud_firestore/cloud_firestore.dart';

/// The two offices that share student data.
enum Office {
  registrar('Registrar'),
  bursar('Bursar');

  final String label;
  const Office(this.label);

  Office get other => this == registrar ? bursar : registrar;
}

/// One office telling the other that it changed shared student data.
class OfficeAlert {
  final String id;
  final Office from;
  final Office to;

  /// The admission number or payment code of the student's shared records.
  final String key;
  final String summary;
  final String byName;
  final DateTime at;
  final bool seen;

  const OfficeAlert({
    required this.id,
    required this.from,
    required this.to,
    required this.key,
    required this.summary,
    required this.byName,
    required this.at,
    required this.seen,
  });

  factory OfficeAlert.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return OfficeAlert(
      id: doc.id,
      from: Office.values.byName(data['fromOffice'] as String),
      to: Office.values.byName(data['toOffice'] as String),
      key: data['key'] as String,
      summary: data['summary'] as String,
      byName: data['byName'] as String,
      at: (data['at'] as Timestamp).toDate(),
      seen: data['seen'] as bool,
    );
  }
}

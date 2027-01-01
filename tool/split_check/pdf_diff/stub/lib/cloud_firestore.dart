class Timestamp { final DateTime _d; Timestamp.fromDate(DateTime d): _d = d; DateTime toDate() => _d; }
class DocumentSnapshot<T> { T? data() => null; String get id => ''; }
class QueryDocumentSnapshot<T> extends DocumentSnapshot<T> {}
class FieldValue { FieldValue._(); static FieldValue serverTimestamp() => FieldValue._(); }

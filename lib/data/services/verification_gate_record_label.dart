part of 'verification_gate.dart';

/// A record's [field] for a request's summary; [fallback] if unreadable.
Future<String> recordLabel(
  String path, {
  String field = 'name',
  String fallback = 'a record',
}) async {
  try {
    final data = (await FirebaseFirestore.instance.doc(path).get()).data();
    return data?[field] as String? ?? fallback;
  } on FirebaseException {
    return fallback;
  }
}

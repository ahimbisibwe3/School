part of 'result_pdf.dart';

/// The Registrar who set the dates, as saved with them; null if none did.
PrintedSignature? _signedInDates(Map<String, CircularDates> dates) {
  for (final d in dates.values) {
    if (d.signedName.trim().isNotEmpty) {
      return (name: d.signedName, position: d.signedPosition, date: null);
    }
  }
  return null;
}

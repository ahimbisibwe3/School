/// How a registered student's interview went. The interview is done on paper,
/// marked by the administration and brought to the Registrar, who records the
/// pass and the score. Stored in `student_interviews`, keyed like `student_bio`.
class StudentInterview {
  /// The mark out of 100, one decimal at most.
  final num score;

  /// `yyyy-mm-dd`, or empty.
  final String date;

  const StudentInterview({required this.score, this.date = ''});

  /// Null when nothing has been recorded.
  static StudentInterview? fromMap(Map<String, dynamic>? data) {
    final score = data?['score'];
    if (data?['result'] != 'passed' || score is! num) return null;
    return StudentInterview(
      score: score,
      date: data?['date'] is String ? data!['date'] as String : '',
    );
  }

  /// Whether [value] is a mark the rules accept: 0 to 100, one decimal at most.
  static bool validScore(num value) =>
      value >= 0 && value <= 100 && (value * 10).round() == value * 10;

  /// "72 out of 100", or "72.5 out of 100".
  static String scoreText(num score) =>
      '${score == score.roundToDouble() ? score.toInt() : score} out of 100';
}

part of 'publish_rules.dart';

/// Everything publishing would do, for the Registrar to read before
/// confirming.
class PublishPlan {
  final List<PublishOutcome> outcomes;
  const PublishPlan(this.outcomes);

  /// Students publishing does something for.
  List<PublishOutcome> get work => [
        for (final o in outcomes)
          if (o.hasWork) o,
      ];

  List<PublishOutcome> withChange(PublishChange change) => [
        for (final o in work)
          if (o.change == change) o,
      ];

  int get missedPapers => work.fold(0, (n, o) => n + o.missed.length);

  /// Papers carried as retakes by the students publishing touches.
  int get retakePapers => work.fold(0, (n, o) => n + o.retakesCarried);

  /// For example `3 pushbacks, 1 termination, 12 retakes`.
  String get headline {
    String count(int n, String one, String many) => '$n ${n == 1 ? one : many}';
    final parts = [
      for (final (change, one, many) in const [
        (PublishChange.pushback, 'pushback', 'pushbacks'),
        (PublishChange.termination, 'termination', 'terminations'),
        (PublishChange.completed, 'completed course', 'completed courses'),
        (PublishChange.retake, 'student on retake', 'students on retake'),
      ])
        if (withChange(change).isNotEmpty)
          count(withChange(change).length, one, many),
      if (retakePapers > 0) count(retakePapers, 'retake', 'retakes'),
    ];
    return parts.isEmpty ? 'No automatic changes' : parts.join(', ');
  }
}

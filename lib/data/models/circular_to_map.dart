part of 'circular.dart';

extension CircularToMap on Circular {
  /// What a draft writes, without the stamp. Publishing sets the status and
  /// `publishedAt` itself.
  Map<String, dynamic> toMap() => {
        'semester': semester,
        'title': title.trim(),
        'scope': scope.key,
        'target': target,
        'bio': bio,
        'hide': hidden,
        'status': 'draft',
        'intro': intro,
        'closing': closing,
        'payment': payment.toMap(),
      };

  /// A new draft for [to] with the same wording and payment details.
  Circular copyAsDraft(
    String to, {
    String? title,
    CircularScope? scope,
    String? target,
  }) =>
      Circular(
        semester: to,
        title: title ?? this.title,
        scope: scope ?? this.scope,
        target: target ?? this.target,
        bio: bio,
        hidden: hidden,
        intro: intro,
        closing: closing,
        payment: payment,
      );
}

import 'circular.dart';
import 'circular_class.dart';

/// What stops [circular] from being published with these [classes]. Empty when
/// it can go out. Every class must be valid and its saved total must equal
/// the sum of its lines.
List<String> circularPublishProblems(
  Circular circular,
  List<CircularClass> classes,
) =>
    [
      if (!circular.isDraft) 'This circular is already published.',
      if (classes.isEmpty) 'Add at least one class before publishing.',
      ...circular.problems,
      for (final c in classes)
        for (final p in c.problems) '${c.label}: $p',
    ];

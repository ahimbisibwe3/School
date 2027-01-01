import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/coursework_settings.dart';

void main() {
  const s = CourseworkSettings(
    passPercent: 50,
    bands: [GradeBand('F', 0), GradeBand('D', 50), GradeBand('A+', 90)],
    defaultComponents: [
      CourseworkComponent('test', 'Test', 30),
      CourseworkComponent('practical', 'Practical', 20),
    ],
  );

  test('the percentage is the total over the maximum of every part', () {
    expect(s.percentOf({'test': 15, 'practical': 10}, 'x'), 50);
    expect(s.percentOf({'test': 30}, 'x'), 60);
  });

  test('no grade and no retake until every part is marked', () {
    expect(s.gradeFor({'test': 1}, 'x'), isNull);
    expect(s.isRetake({'test': 1}, 'x'), isFalse);
    expect(s.isRetake({'test': 1, 'practical': 1}, 'x'), isTrue);
  });

  test('the grade is the highest band reached; the pass mark can differ', () {
    expect(s.gradeFor({'test': 30, 'practical': 20}, 'x'), 'A+');
    expect(s.gradeFor({'test': 15, 'practical': 10}, 'x'), 'D');
    expect(s.gradeFor({'test': 5, 'practical': 5}, 'x'), 'F');
    const strict = CourseworkSettings(
      passPercent: 60,
      bands: [GradeBand('F', 0), GradeBand('D', 50)],
      defaultComponents: [CourseworkComponent('c', 'C', 100)],
    );
    expect(strict.gradeFor({'c': 55}, 'x'), 'D');
    expect(strict.isRetake({'c': 55}, 'x'), isTrue);
  });

  test('a subject with its own parts uses them', () {
    final custom = CourseworkSettings(
      passPercent: 50,
      bands: s.bands,
      defaultComponents: s.defaultComponents,
      subjectComponents: const {
        'sub1': [CourseworkComponent('only', 'Only', 10)],
      },
    );
    expect(custom.componentsFor('sub1').length, 1);
    expect(custom.componentsFor('other').length, 2);
    expect(custom.percentOf({'only': 5}, 'sub1'), 50);
  });

  test('marks are checked against each part\'s maximum', () {
    const part = CourseworkComponent('t', 'T', 30);
    expect(CourseworkSettings.errorFor(part, ''), isNull);
    expect(CourseworkSettings.errorFor(part, '30'), isNull);
    expect(CourseworkSettings.errorFor(part, '12.5'), isNull);
    expect(CourseworkSettings.errorFor(part, '31'), '0 to 30');
    expect(CourseworkSettings.errorFor(part, '-1'), '0 to 30');
    expect(CourseworkSettings.errorFor(part, '1.25'), '0 to 30');
  });

  test('settings are checked before saving', () {
    expect(s.validate(), isNull);
    expect(CourseworkSettings.defaults.validate(), isNull);
    CourseworkSettings with_({double? pass, List<GradeBand>? bands}) =>
        CourseworkSettings(
          passPercent: pass ?? 50,
          bands: bands ?? s.bands,
          defaultComponents: s.defaultComponents,
        );
    expect(with_(pass: 0).validate(), isNotNull);
    expect(with_(pass: 101).validate(), isNotNull);
    expect(with_(bands: const [GradeBand('F', 10)]).validate(), isNotNull);
    expect(
        with_(bands: const [GradeBand('F', 0), GradeBand('D', 0)]).validate(),
        isNotNull);
  });

  test('settings survive a round trip and fall back to defaults', () {
    final back = CourseworkSettings.fromMap(s.toMap());
    expect(back.bands.map((b) => b.grade), ['F', 'D', 'A+']);
    expect(back.defaultComponents.length, 2);
    expect(CourseworkSettings.fromMap(null).passPercent, 50);
  });
}

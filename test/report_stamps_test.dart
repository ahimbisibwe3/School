import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/director_report.dart';

void main() {
  group('ReportStamp', () {
    test('a preparer\'s stamp carries initials and the typed type', () {
      final written = ReportStamp.of(
        uid: 'u1',
        name: 'Grace Akello',
        role: 'deputyPrincipal',
      ).toWrite({'type': 'typed'});
      expect(written, {
        'uid': 'u1',
        'name': 'Grace Akello',
        'role': 'deputyPrincipal',
        'initials': 'GA',
        'type': 'typed',
      });
    });

    test('the Principal\'s mark carries mark, not type', () {
      final written = ReportStamp.of(
        uid: 'u2',
        name: 'Pat Principal',
        role: 'principal',
      ).toWrite({'mark': 'verified'});
      expect(written['mark'], 'verified');
      expect(written.containsKey('type'), isFalse);
    });

    test('prints name, initials and the role as a position', () {
      expect(
        const ReportStamp(
          uid: 'u1',
          name: 'Grace Akello',
          role: 'deputyPrincipal',
          initials: 'GA',
        ).line(),
        'Grace Akello (GA), Deputy Principal',
      );
      expect(
        const ReportStamp(
          uid: 'u2',
          name: 'Pat Principal',
          role: 'principal',
          initials: 'PP',
        ).line(),
        'Pat Principal (PP), Principal',
      );
    });
  });

  group('a released report', () {
    test('reads the stamps when it has them', () {
      final report = DirectorReport.fromMap('academic_2026-S1_v1', {
        'type': 'academic',
        'period': '2026-S1',
        'version': 1,
        'title': 'T',
        'releasedByName': 'Pat Principal',
        'releasedByRole': 'principal',
        'preparedBy': {
          'uid': 'u1',
          'name': 'Grace Akello',
          'role': 'deputyPrincipal',
          'initials': 'GA',
          'type': 'typed',
        },
        'verifiedBy': {
          'uid': 'u2',
          'name': 'Pat Principal',
          'role': 'principal',
          'initials': 'PP',
          'mark': 'verified',
        },
      });
      expect(report.preparedBy!.initials, 'GA');
      expect(report.verifiedBy!.name, 'Pat Principal');
    });

    test('one released before the stamps has none', () {
      final report = DirectorReport.fromMap('academic_2026-S1_v1', {
        'type': 'academic',
        'period': '2026-S1',
        'version': 1,
        'title': 'T',
      });
      expect(report.preparedBy, isNull);
      expect(report.verifiedBy, isNull);
    });
  });
}

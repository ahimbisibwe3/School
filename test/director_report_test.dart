import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/director_report.dart';

DirectorReport _r(String period, int version) => DirectorReport(
      id: DirectorReport.idFor('academic', period, version),
      type: 'academic',
      period: period,
      version: version,
      title: 'Academic $period',
    );

void main() {
  test('a typed report name becomes an id key', () {
    expect(DirectorReportType.keyFor('Academic'), 'academic');
    expect(DirectorReportType.keyFor('student lifecycle'), 'lifecycle');
    expect(DirectorReportType.keyFor('  Health & Safety! '), 'health-safety');
    expect(DirectorReportType.keyFor('x'), isNull);
    expect(DirectorReportType.keyFor('a' * 50)!.length, 30);
  });

  test('a report is called what its Principal named it', () {
    expect(_r('2026-07', 1).typeLabel, 'Academic');
    final custom = DirectorReport(
      id: 'health-safety_2026-07_v1',
      type: 'health-safety',
      typeName: 'Health and safety',
      period: '2026-07',
      version: 1,
      title: 'Health and safety report, 2026-07',
    );
    expect(custom.typeLabel, 'Health and safety');
  });

  test('the id is type, period and version', () {
    expect(
      DirectorReport.idFor('academic', '2026-S1', 2),
      'academic_2026-S1_v2',
    );
  });

  test('only the newest version of each period is listed', () {
    final list = DirectorReport.latestPerPeriod([
      _r('2026-S1', 1),
      _r('2026-S1', 2),
      _r('2025-S2', 1),
    ]);
    expect(list.map((r) => '${r.period} v${r.version}'),
        ['2026-S1 v2', '2025-S2 v1']);
  });

  test('a period skipped between releases shows as missing', () {
    expect(
      DirectorReport.missingPeriods(['2025-S1', '2026-S1']),
      ['2025-S2'],
    );
    expect(
      DirectorReport.missingPeriods(['2025-S1', '2025-S2', '2026-S1']),
      isEmpty,
    );
  });

  test('periods named by month or quarter are checked too', () {
    expect(
      DirectorReport.missingPeriods(['2026-05', '2026-08']),
      ['2026-06', '2026-07'],
    );
    expect(
      DirectorReport.missingPeriods(['2026-11', '2027-02']),
      ['2026-12', '2027-01'],
    );
    expect(
      DirectorReport.missingPeriods(['2026-Q1', '2026-Q3']),
      ['2026-Q2'],
    );
  });

  test('one naming form does not make the other look missing', () {
    expect(
      DirectorReport.missingPeriods(['2025-S2', '2026-S1', '2026-07']),
      isEmpty,
    );
    expect(DirectorReport.missingPeriods(['Term-1', 'Term-3']), isEmpty);
  });

  test('one release, or none, has nothing missing', () {
    expect(DirectorReport.missingPeriods(['2026-S1']), isEmpty);
    expect(DirectorReport.missingPeriods(const []), isEmpty);
  });
}

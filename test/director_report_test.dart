import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/director_report.dart';

DirectorReport _r(String period, int version) => DirectorReport(
      id: DirectorReport.idFor(DirectorReportType.academic, period, version),
      type: DirectorReportType.academic,
      period: period,
      version: version,
      title: 'Academic $period',
    );

void main() {
  test('the id is type, period and version', () {
    expect(
      DirectorReport.idFor(DirectorReportType.academic, '2026-S1', 2),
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

  test('one release, or none, has nothing missing', () {
    expect(DirectorReport.missingPeriods(['2026-S1']), isEmpty);
    expect(DirectorReport.missingPeriods(const []), isEmpty);
  });
}

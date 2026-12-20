import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:configsch_mobile_app/core/router/app_routes.dart';
import 'package:configsch_mobile_app/data/models/director_report.dart';
import 'package:configsch_mobile_app/screens/director/director_updates.dart';
import 'package:configsch_mobile_app/widgets/staff/director_drawer.dart';
import 'package:configsch_mobile_app/widgets/staff/staff_drawer.dart';

DirectorReport _r(String period, int version, int day) => DirectorReport(
      id: DirectorReport.idFor(DirectorReportType.academic, period, version),
      type: DirectorReportType.academic,
      period: period,
      version: version,
      title: 'Academic $period',
      releasedAt: DateTime(2026, 1, day),
    );

void main() {
  test('updates list newest released first, all versions together', () {
    final groups = recentReportGroups([
      _r('2025-S2', 1, 1),
      _r('2026-S1', 1, 2),
      _r('2026-S1', 2, 5),
    ]);
    expect(groups.length, 2);
    expect(groups.first.map((r) => r.version), [2, 1]);
    expect(groups.first.first.period, '2026-S1');
  });

  test('updates keep only the newest few', () {
    final groups = recentReportGroups([
      for (var i = 1; i <= 5; i++) _r('2026-S$i', 1, i),
    ]);
    expect(groups.length, 3);
  });

  testWidgets('accordion footer shows after the sections', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DrawerAccordion(
            onAct: (action) => action(),
            sections: [
              DrawerSection(icon: Icons.person, label: 'Profile', onTap: () {}),
            ],
            footer: const [ListTile(title: Text('Notices'))],
          ),
        ),
      ),
    );
    final profile = tester.getTopLeft(find.text('Profile')).dy;
    final notices = tester.getTopLeft(find.text('Notices')).dy;
    expect(notices, greaterThan(profile));
  });

  test('drawer rows are in the agreed order', () {
    final sections = directorSections(onGo: (_) {});
    expect(sections.map((s) => s.label), [
      'Profile',
      'School profile',
      'Directors',
      'Principal and Deputy',
      'Principal and approvals',
      'Staff and tutors',
      'Reports',
    ]);
    expect(sections.every((s) => s.entries.isEmpty), isTrue);
  });

  test('the current row is highlighted and does not navigate', () {
    final went = <String>[];
    final sections = directorSections(current: 'reports', onGo: went.add);
    expect(
      sections.where((s) => s.selected).map((s) => s.label),
      ['Reports'],
    );
    for (final s in sections) {
      s.onTap!();
    }
    expect(went, [
      AppRoutes.directorProfile,
      AppRoutes.directorSchool,
      AppRoutes.directorDirectors,
      AppRoutes.directorPrincipalInfo,
      AppRoutes.directorPrincipal,
      AppRoutes.directorStaff,
    ]);
  });
}

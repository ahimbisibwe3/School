import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/academic_structure.dart';
import 'package:configsch_mobile_app/core/constants/course_catalogue.dart';

void main() {
  const track = ProgramType.certificateNursing;

  test('every listed class exists and codes are unique', () {
    final ids = <String>[];
    kCourseCatalogue.forEach((programType, classes) {
      classes.forEach((key, units) {
        final semesters = kTrackDefinitions[programType]!.semestersPerYear;
        expect(key.$2, lessThanOrEqualTo(semesters[key.$1]!));
        ids.addAll(units.map((u) => standardSubjectId(programType, u)));
      });
    });
    expect(ids.toSet(), hasLength(ids.length));
    // Three papers and a practical in each of the five semesters, for both
    // certificates (codes read: prefix, year, semester, paper).
    const prefixes = {
      ProgramType.certificateNursing: 'CN',
      ProgramType.certificateMidwifery: 'CM',
    };
    prefixes.forEach((programType, prefix) {
      kTrackDefinitions[programType]!.semestersPerYear.forEach((year, count) {
        for (var semester = 1; semester <= count; semester++) {
          expect(
            standardUnits(programType, year, semester).map((u) => u.code),
            [for (var n = 1; n <= 4; n++) '$prefix $year$semester$n'],
            reason: '$prefix year $year semester $semester',
          );
        }
      });
    });
  });

  test('Certificate Midwifery units are as the curriculum lists them', () {
    const cm = ProgramType.certificateMidwifery;
    String title(int year, int semester, int paper) =>
        standardUnits(cm, year, semester)[paper - 1].title;

    expect(title(1, 1, 1), 'Anatomy and Physiology I and First Aid');
    expect(title(1, 1, 3), 'Personal and Community Health and Microbiology');
    expect(title(1, 2, 1), 'Anatomy and Physiology II');
    expect(title(2, 1, 1), 'Obstetric Anatomy');
    expect(title(2, 1, 2), 'Midwifery I and Pharmacology');
    expect(title(2, 2, 1), 'Midwifery II and Tropical Medicine');
    expect(title(2, 2, 2), 'Paediatric Nursing II and Pharmacology II');
    expect(title(3, 1, 1), 'Gynaecology and Reproductive Health');
    expect(title(3, 1, 2), 'Mental Health, Guidance and Counselling');

    // The practical in every semester is paper 4, listed as "Practicals".
    for (final (year, semester) in [(1, 1), (1, 2), (2, 1), (2, 2), (3, 1)]) {
      final practical = standardUnits(cm, year, semester)[3];
      expect(practical.code, 'CM $year${semester}4');
      expect(practical.title, 'Practicals');
    }

    // No asterisks or other footnote marks leak into titles.
    for (final classes in kCourseCatalogue.values) {
      for (final units in classes.values) {
        for (final unit in units) {
          expect(unit.title.contains('*'), isFalse, reason: unit.code);
        }
      }
    }
  });

  test('Diploma Extension Nursing units are as the curriculum lists them', () {
    const dne = ProgramType.diplomaExtensionNursing;
    List<String> codes(int year, int semester) =>
        standardUnits(dne, year, semester).map((u) => u.code).toList();
    String title(int year, int semester, String code) => standardUnits(
          dne,
          year,
          semester,
        ).firstWhere((u) => u.code == code).title;

    // Every class of the track is covered, and no other class is invented.
    final semesters = kTrackDefinitions[dne]!.semestersPerYear;
    expect(semesters, {1: 2, 2: 1});
    expect(
      kCourseCatalogue[dne]!.keys.toSet(),
      {(1, 1), (1, 2), (2, 1)},
    );

    expect(codes(1, 1), ['DNE 111', 'DNE 112', 'DNE 113', 'DNE 114', 'DNE 115']);
    expect(codes(1, 2), ['DNE 121', 'DNE 122', 'DNE 123', 'DNE 124', 'DNE 125']);
    expect(codes(2, 1), ['DNE 211', 'DNE 212', 'DNE 213', 'DNE 214']);

    expect(title(1, 1, 'DNE 111'), 'Foundations of Nursing III');
    expect(title(1, 1, 'DNE 112'), 'Medical Nursing III');
    expect(title(1, 1, 'DNE 113'), 'Surgery III and Paediatric Nursing II');
    expect(title(1, 1, 'DNE 114'), 'Mental Health II and Pharmacology III');
    expect(title(1, 2, 'DNE 121'),
        'Primary Healthcare and Community Based Healthcare');
    expect(title(1, 2, 'DNE 122'), 'Applied Research and Teaching Methodology');
    expect(title(1, 2, 'DNE 123'), 'Palliative Care');
    expect(title(1, 2, 'DNE 124'),
        'Disaster Management, Occupational Health and Safety');
    expect(title(2, 1, 'DNE 211'), 'Paediatric Nursing II');
    expect(title(2, 1, 'DNE 212'), 'Gynaecology II and Reproductive Health');
    expect(title(2, 1, 'DNE 213'),
        'Health Service Management and Entrepreneurship');

    // The practicals are 115, 125 and 214, each listed as "Practicals".
    for (final code in ['DNE 115', 'DNE 125', 'DNE 214']) {
      final all = [
        for (final units in kCourseCatalogue[dne]!.values) ...units,
      ];
      expect(all.firstWhere((u) => u.code == code).title, 'Practicals');
    }
    expect(
      [
        for (final units in kCourseCatalogue[dne]!.values)
          for (final u in units)
            if (u.title == 'Practicals') u.code,
      ],
      ['DNE 115', 'DNE 125', 'DNE 214'],
    );
  });

  test('Diploma Extension Midwifery units are as the curriculum lists them', () {
    const dme = ProgramType.diplomaExtensionMidwifery;
    List<String> codes(int year, int semester) =>
        standardUnits(dme, year, semester).map((u) => u.code).toList();
    String title(int year, int semester, String code) => standardUnits(
          dme,
          year,
          semester,
        ).firstWhere((u) => u.code == code).title;

    // Every class of the track is covered, and no other class is invented.
    final semesters = kTrackDefinitions[dme]!.semestersPerYear;
    expect(semesters, {1: 2, 2: 1});
    expect(
      kCourseCatalogue[dme]!.keys.toSet(),
      {(1, 1), (1, 2), (2, 1)},
    );

    expect(codes(1, 1), ['DME 111', 'DME 112', 'DME 113', 'DME 114', 'DME 115']);
    expect(codes(1, 2), ['DME 121', 'DME 122', 'DME 123', 'DME 124', 'DME 125']);
    expect(codes(2, 1), ['DME 211', 'DME 212', 'DME 213', 'DME 214']);

    expect(title(1, 1, 'DME 111'), 'Midwifery I and Obstetric Anatomy');
    expect(title(1, 1, 'DME 112'), 'Gynaecology and Reproductive Health');
    expect(title(1, 1, 'DME 113'), 'Mental Health and Pharmacology');
    expect(title(1, 1, 'DME 114'), 'Tropical Medicine and Community Health');
    expect(title(1, 2, 'DME 121'), 'Midwifery II');
    expect(title(1, 2, 'DME 122'), 'Applied Research and Teaching Methodology');
    expect(title(1, 2, 'DME 123'), 'Paediatric Nursing I and Palliative Care');
    expect(title(1, 2, 'DME 124'),
        'Disaster Management, Occupational Health and Safety');
    expect(title(2, 1, 'DME 211'), 'Midwifery III');
    expect(title(2, 1, 'DME 212'), 'Paediatric Nursing II');
    expect(title(2, 1, 'DME 213'),
        'Health Service Management and Entrepreneurship');

    // The practicals are 115, 125 and 214, each listed as "Practicals".
    expect(
      [
        for (final units in kCourseCatalogue[dme]!.values)
          for (final u in units)
            if (u.title == 'Practicals') u.code,
      ],
      ['DME 115', 'DME 125', 'DME 214'],
    );
  });

  test('DME and DNE share some titles but never the same subject id', () {
    final dme = standardUnits(ProgramType.diplomaExtensionMidwifery, 1, 2)[1];
    final dne = standardUnits(ProgramType.diplomaExtensionNursing, 1, 2)[1];
    expect(dme.title, dne.title); // Applied Research and Teaching Methodology
    expect(
      standardSubjectId(ProgramType.diplomaExtensionMidwifery, dme),
      isNot(standardSubjectId(ProgramType.diplomaExtensionNursing, dne)),
    );
  });

  test('Diploma in Nursing Direct units are as the curriculum lists them', () {
    const dnd = ProgramType.diplomaDirectNursing;
    List<String> codes(int year, int semester) =>
        standardUnits(dnd, year, semester).map((u) => u.code).toList();
    String title(int year, int semester, String code) => standardUnits(
          dnd,
          year,
          semester,
        ).firstWhere((u) => u.code == code).title;

    // Every class of the track is covered, and no other class is invented.
    expect(kTrackDefinitions[dnd]!.semestersPerYear, {1: 2, 2: 2, 3: 2});
    expect(
      kCourseCatalogue[dnd]!.keys.toSet(),
      {(1, 1), (1, 2), (2, 1), (2, 2), (3, 1), (3, 2)},
    );

    expect(codes(1, 1), ['DND 111', 'DND 112', 'DND 113', 'DND 114', 'DND 115']);
    expect(codes(1, 2), ['DND 121', 'DND 122', 'DND 123', 'DND 124', 'DND 125']);
    expect(codes(2, 1), ['DND 211', 'DND 212', 'DND 213', 'DND 214', 'DND 215']);
    expect(codes(2, 2), ['DND 221', 'DND 222', 'DND 223', 'DND 224', 'DND 225']);
    expect(codes(3, 1), ['DND 311', 'DND 312', 'DND 313', 'DND 314', 'DND 315']);
    expect(codes(3, 2), ['DND 321', 'DND 322', 'DND 323', 'DND 324']);

    expect(title(1, 1, 'DND 111'), 'Anatomy and Physiology I and First Aid');
    expect(title(1, 1, 'DND 112'),
        'Foundations of Nursing I, Sociology and Psychology');
    expect(title(1, 1, 'DND 113'), 'Guidance and Counselling and Basic Computer');
    expect(title(1, 1, 'DND 114'), 'Microbiology, Personal and Communal Health');
    expect(title(1, 2, 'DND 121'), 'Anatomy and Physiology II');
    expect(title(1, 2, 'DND 122'), 'Foundations of Nursing II');
    expect(title(1, 2, 'DND 123'), 'Medical Nursing I and Pharmacology I');
    expect(title(1, 2, 'DND 124'), 'Surgical Nursing I and Paediatric Nursing I');
    expect(title(2, 1, 'DND 211'), 'Medical Nursing II and Tropical Medicine');
    expect(title(2, 1, 'DND 212'), 'Surgical Nursing II');
    expect(title(2, 1, 'DND 213'), 'Gynaecology I and Reproductive Health I');
    expect(title(2, 1, 'DND 214'), 'Mental Health Nursing I and Pharmacology II');
    expect(title(2, 2, 'DND 221'), 'Foundations of Nursing III');
    expect(title(2, 2, 'DND 222'), 'Medical Nursing III');
    expect(title(2, 2, 'DND 223'),
        'Surgical Nursing III and Paediatric Nursing II');
    expect(title(2, 2, 'DND 224'),
        'Mental Health Nursing II and Pharmacology III');
    expect(title(3, 1, 'DND 311'),
        'Primary Health Care and Community Based Health Care');
    expect(title(3, 1, 'DND 312'), 'Applied Research and Teaching Methodology');
    expect(title(3, 1, 'DND 313'), 'Palliative Care Nursing');
    expect(title(3, 1, 'DND 314'),
        'Disaster Management, Occupational Health and Safety');
    expect(title(3, 2, 'DND 321'), 'Paediatric Nursing III');
    expect(title(3, 2, 'DND 322'), 'Gynaecology II and Reproductive Health II');
    expect(title(3, 2, 'DND 323'),
        'Health Services Management and Entrepreneurship');

    // The practicals are 115, 125, 215, 225, 315 and 324, each listed as
    // "Practicals".
    expect(
      [
        for (final units in kCourseCatalogue[dnd]!.values)
          for (final u in units)
            if (u.title == 'Practicals') u.code,
      ],
      ['DND 115', 'DND 125', 'DND 215', 'DND 225', 'DND 315', 'DND 324'],
    );
  });

  test('Diploma in Midwifery Direct units are as the curriculum lists them', () {
    const dmd = ProgramType.diplomaDirectMidwifery;
    List<String> codes(int year, int semester) =>
        standardUnits(dmd, year, semester).map((u) => u.code).toList();
    String title(int year, int semester, String code) => standardUnits(
          dmd,
          year,
          semester,
        ).firstWhere((u) => u.code == code).title;

    // Every class of the track is covered, and no other class is invented.
    expect(kTrackDefinitions[dmd]!.semestersPerYear, {1: 2, 2: 2, 3: 2});
    expect(
      kCourseCatalogue[dmd]!.keys.toSet(),
      {(1, 1), (1, 2), (2, 1), (2, 2), (3, 1), (3, 2)},
    );

    expect(codes(1, 1), ['DMD 111', 'DMD 112', 'DMD 113', 'DMD 114', 'DMD 115']);
    expect(codes(1, 2), ['DMD 121', 'DMD 122', 'DMD 123', 'DMD 124', 'DMD 125']);
    expect(codes(2, 1), ['DMD 211', 'DMD 212', 'DMD 213', 'DMD 214', 'DMD 215']);
    expect(codes(2, 2), ['DMD 221', 'DMD 222', 'DMD 223', 'DMD 224', 'DMD 225']);
    expect(codes(3, 1), ['DMD 311', 'DMD 312', 'DMD 313', 'DMD 314', 'DMD 315']);
    expect(codes(3, 2), ['DMD 321', 'DMD 322', 'DMD 323', 'DMD 324']);

    expect(title(1, 1, 'DMD 111'), 'Anatomy and Physiology I and First Aid');
    expect(title(1, 1, 'DMD 112'),
        'Foundations of Nursing I, Sociology and Psychology');
    expect(title(1, 1, 'DMD 113'), 'Guidance and Counselling and Basic Computer');
    expect(title(1, 1, 'DMD 114'), 'Microbiology, Personal and Communal Health');
    expect(title(1, 2, 'DMD 121'), 'Anatomy and Physiology II');
    expect(title(1, 2, 'DMD 122'), 'Foundations of Nursing II');
    expect(title(1, 2, 'DMD 123'), 'Pharmacology I');
    expect(title(1, 2, 'DMD 124'), 'Community Health');
    expect(title(2, 1, 'DMD 211'), 'Obstetrical Anatomy');
    expect(title(2, 1, 'DMD 212'), 'Midwifery I');
    expect(title(2, 1, 'DMD 213'), 'Gynaecology I and Reproductive Health I');
    expect(title(2, 1, 'DMD 214'), 'Mental Health Nursing and Pharmacology II');
    expect(title(2, 2, 'DMD 221'), 'Midwifery II');
    expect(title(2, 2, 'DMD 222'), 'Paediatric Nursing I');
    expect(title(2, 2, 'DMD 223'), 'Gynaecology II and Reproductive Health II');
    expect(title(2, 2, 'DMD 224'), 'Tropical Medicine');
    expect(title(3, 1, 'DMD 311'), 'Midwifery III');
    expect(title(3, 1, 'DMD 312'), 'Applied Research and Teaching Methodology');
    expect(title(3, 1, 'DMD 313'),
        'Paediatric Nursing I and Palliative Care Nursing');
    expect(title(3, 1, 'DMD 314'),
        'Disaster Management, Occupational Health and Safety');
    expect(title(3, 2, 'DMD 321'), 'Midwifery IV');
    expect(title(3, 2, 'DMD 322'), 'Paediatric Nursing II');
    expect(title(3, 2, 'DMD 323'),
        'Health Services Management and Entrepreneurship');

    // The practicals are 115, 125, 215, 225, 315 and 324, each listed as
    // "Practicals".
    expect(
      [
        for (final units in kCourseCatalogue[dmd]!.values)
          for (final u in units)
            if (u.title == 'Practicals') u.code,
      ],
      ['DMD 115', 'DMD 125', 'DMD 215', 'DMD 225', 'DMD 315', 'DMD 324'],
    );
  });

  test('DMD and DND share some titles but never the same subject id', () {
    final dmd = standardUnits(ProgramType.diplomaDirectMidwifery, 1, 2)[0];
    final dnd = standardUnits(ProgramType.diplomaDirectNursing, 1, 2)[0];
    expect(dmd.title, dnd.title); // Anatomy and Physiology II
    expect(
      standardSubjectId(ProgramType.diplomaDirectMidwifery, dmd),
      isNot(standardSubjectId(ProgramType.diplomaDirectNursing, dnd)),
    );
  });

  test('Midwifery and Nursing papers never collide', () {
    final nursing = standardUnits(ProgramType.certificateNursing, 1, 1)[0];
    final midwifery = standardUnits(ProgramType.certificateMidwifery, 1, 1)[0];
    expect(
      standardSubjectId(ProgramType.certificateNursing, nursing),
      isNot(standardSubjectId(ProgramType.certificateMidwifery, midwifery)),
    );
    // A Nursing subject in a Midwifery class is not mistaken for a CM unit.
    expect(
      hasUnit(ProgramType.certificateMidwifery, midwifery,
          [(id: 'certificateNursing_CN111', name: 'CN 111 Anatomy')]),
      isFalse,
    );
  });

  test('a unit is recognised however it was added', () {
    final unit = standardUnits(track, 1, 2)[0]; // Anatomy II
    bool has(String id, String name) =>
        hasUnit(track, unit, [(id: id, name: name)]);
    expect(has('certificateNursing_CN121', 'Renamed'), isTrue);
    expect(has('abc', ' anatomy and physiology ii'), isTrue);
    expect(has('abc', 'CN121 Anatomy'), isTrue);
    expect(has('abc', 'Anatomy'), isFalse);
    final practical = standardUnits(track, 2, 1)[3];
    expect(
      hasUnit(track, practical, [(id: 'abc', name: 'Practicals')]),
      isFalse,
    );
  });
}

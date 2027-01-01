// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/constants/course_catalogue.dart';

void main() {
  const track = ProgramType.certificateNursing;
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
}

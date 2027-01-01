// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/constants/course_catalogue.dart';

void main() {
  const track = ProgramType.certificateNursing;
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
}

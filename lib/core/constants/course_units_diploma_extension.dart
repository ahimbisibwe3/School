part of 'course_catalogue.dart';

// Diploma Extension Nursing: three semesters; Y1 four papers, Y2S1 three, plus
// practicals.
const _diplomaExtensionNursing = <(int, int), List<CourseUnit>>{
  (1, 1): [
    CourseUnit('DNE 111', 'Foundations of Nursing III'),
    CourseUnit('DNE 112', 'Medical Nursing III'),
    CourseUnit('DNE 113', 'Surgery III and Paediatric Nursing II'),
    CourseUnit('DNE 114', 'Mental Health II and Pharmacology III'),
    CourseUnit('DNE 115', 'Practicals'),
  ],
  (1, 2): [
    CourseUnit('DNE 121', 'Primary Healthcare and Community Based Healthcare'),
    CourseUnit('DNE 122', 'Applied Research and Teaching Methodology'),
    CourseUnit('DNE 123', 'Palliative Care'),
    CourseUnit('DNE 124', 'Disaster Management, Occupational Health and Safety'),
    CourseUnit('DNE 125', 'Practicals'),
  ],
  (2, 1): [
    CourseUnit('DNE 211', 'Paediatric Nursing II'),
    CourseUnit('DNE 212', 'Gynaecology II and Reproductive Health'),
    CourseUnit('DNE 213', 'Health Service Management and Entrepreneurship'),
    CourseUnit('DNE 214', 'Practicals'),
  ],
};

// Diploma Extension Midwifery: same shape as Extension Nursing.
const _diplomaExtensionMidwifery = <(int, int), List<CourseUnit>>{
  (1, 1): [
    CourseUnit('DME 111', 'Midwifery I and Obstetric Anatomy'),
    CourseUnit('DME 112', 'Gynaecology and Reproductive Health'),
    CourseUnit('DME 113', 'Mental Health and Pharmacology'),
    CourseUnit('DME 114', 'Tropical Medicine and Community Health'),
    CourseUnit('DME 115', 'Practicals'),
  ],
  (1, 2): [
    CourseUnit('DME 121', 'Midwifery II'),
    CourseUnit('DME 122', 'Applied Research and Teaching Methodology'),
    CourseUnit('DME 123', 'Paediatric Nursing I and Palliative Care'),
    CourseUnit('DME 124', 'Disaster Management, Occupational Health and Safety'),
    CourseUnit('DME 125', 'Practicals'),
  ],
  (2, 1): [
    CourseUnit('DME 211', 'Midwifery III'),
    CourseUnit('DME 212', 'Paediatric Nursing II'),
    CourseUnit('DME 213', 'Health Service Management and Entrepreneurship'),
    CourseUnit('DME 214', 'Practicals'),
  ],
};

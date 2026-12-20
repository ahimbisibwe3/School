part of 'course_catalogue.dart';

// From the UHPAB December 2026 timetable; code = year, semester, paper.
const _certificateNursing = <(int, int), List<CourseUnit>>{
  (1, 1): [
    CourseUnit('CN 111', 'Anatomy and Physiology I and First Aid'),
    CourseUnit('CN 112', 'Foundations of Nursing I and Computer'),
    CourseUnit('CN 113', 'Personal and Community Health and Microbiology'),
    CourseUnit('CN 114', 'Practicals'),
  ],
  (1, 2): [
    CourseUnit('CN 121', 'Anatomy and Physiology II'),
    CourseUnit('CN 122', 'Foundations of Nursing II, Sociology and Psychology'),
    CourseUnit('CN 123', 'Primary Healthcare'),
    CourseUnit('CN 124', 'Practicals'),
  ],
  (2, 1): [
    CourseUnit('CN 211', 'Medical Nursing I and Pharmacology I'),
    CourseUnit('CN 212', 'Surgical Nursing I and Gynaecology'),
    CourseUnit('CN 213', 'Paediatric Nursing I and Palliative Care'),
    CourseUnit('CN 214', 'Practicals'),
  ],
  (2, 2): [
    CourseUnit('CN 221', 'Medical Nursing II and Pharmacology II'),
    CourseUnit('CN 222', 'Surgical Nursing II and Paediatric Nursing II'),
    CourseUnit('CN 223', 'Mental Health and Occupational Health'),
    CourseUnit('CN 224', 'Practicals'),
  ],
  (3, 1): [
    CourseUnit('CN 311', 'Tropical Medicine and Surgical Nursing III'),
    CourseUnit('CN 312', 'Reproductive Health, Guidance and Counselling'),
    CourseUnit('CN 313', 'Health Service Management and Entrepreneurship'),
    CourseUnit('CN 314', 'Practicals'),
  ],
};

// Certificate Midwifery (CM). Practicals are listed by code only.
const _certificateMidwifery = <(int, int), List<CourseUnit>>{
  (1, 1): [
    CourseUnit('CM 111', 'Anatomy and Physiology I and First Aid'),
    CourseUnit('CM 112', 'Foundations of Nursing I and Computer'),
    CourseUnit('CM 113', 'Personal and Community Health and Microbiology'),
    CourseUnit('CM 114', 'Practicals'),
  ],
  (1, 2): [
    CourseUnit('CM 121', 'Anatomy and Physiology II'),
    CourseUnit('CM 122', 'Foundations of Nursing II, Sociology and Psychology'),
    CourseUnit('CM 123', 'Primary Healthcare'),
    CourseUnit('CM 124', 'Practicals'),
  ],
  (2, 1): [
    CourseUnit('CM 211', 'Obstetric Anatomy'),
    CourseUnit('CM 212', 'Midwifery I and Pharmacology'),
    CourseUnit('CM 213', 'Paediatric Nursing I and Palliative Care'),
    CourseUnit('CM 214', 'Practicals'),
  ],
  (2, 2): [
    CourseUnit('CM 221', 'Midwifery II and Tropical Medicine'),
    CourseUnit('CM 222', 'Paediatric Nursing II and Pharmacology II'),
    CourseUnit('CM 223', 'Community Health and Occupational Health'),
    CourseUnit('CM 224', 'Practicals'),
  ],
  (3, 1): [
    CourseUnit('CM 311', 'Gynaecology and Reproductive Health'),
    CourseUnit('CM 312', 'Mental Health, Guidance and Counselling'),
    CourseUnit('CM 313', 'Health Service Management and Entrepreneurship'),
    CourseUnit('CM 314', 'Practicals'),
  ],
};

part of 'course_catalogue.dart';

// Diploma Nursing Direct: 3 years x 2 semesters, four papers plus a practical
// (Y3S2: three).
const _diplomaDirectNursing = <(int, int), List<CourseUnit>>{
  (1, 1): [
    CourseUnit('DND 111', 'Anatomy and Physiology I and First Aid'),
    CourseUnit('DND 112', 'Foundations of Nursing I, Sociology and Psychology'),
    CourseUnit('DND 113', 'Guidance and Counselling and Basic Computer'),
    CourseUnit('DND 114', 'Microbiology, Personal and Communal Health'),
    CourseUnit('DND 115', 'Practicals'),
  ],
  (1, 2): [
    CourseUnit('DND 121', 'Anatomy and Physiology II'),
    CourseUnit('DND 122', 'Foundations of Nursing II'),
    CourseUnit('DND 123', 'Medical Nursing I and Pharmacology I'),
    CourseUnit('DND 124', 'Surgical Nursing I and Paediatric Nursing I'),
    CourseUnit('DND 125', 'Practicals'),
  ],
  (2, 1): [
    CourseUnit('DND 211', 'Medical Nursing II and Tropical Medicine'),
    CourseUnit('DND 212', 'Surgical Nursing II'),
    CourseUnit('DND 213', 'Gynaecology I and Reproductive Health I'),
    CourseUnit('DND 214', 'Mental Health Nursing I and Pharmacology II'),
    CourseUnit('DND 215', 'Practicals'),
  ],
  (2, 2): [
    CourseUnit('DND 221', 'Foundations of Nursing III'),
    CourseUnit('DND 222', 'Medical Nursing III'),
    CourseUnit('DND 223', 'Surgical Nursing III and Paediatric Nursing II'),
    CourseUnit('DND 224', 'Mental Health Nursing II and Pharmacology III'),
    CourseUnit('DND 225', 'Practicals'),
  ],
  (3, 1): [
    CourseUnit('DND 311', 'Primary Health Care and Community Based Health Care'),
    CourseUnit('DND 312', 'Applied Research and Teaching Methodology'),
    CourseUnit('DND 313', 'Palliative Care Nursing'),
    CourseUnit('DND 314', 'Disaster Management, Occupational Health and Safety'),
    CourseUnit('DND 315', 'Practicals'),
  ],
  (3, 2): [
    CourseUnit('DND 321', 'Paediatric Nursing III'),
    CourseUnit('DND 322', 'Gynaecology II and Reproductive Health II'),
    CourseUnit('DND 323', 'Health Services Management and Entrepreneurship'),
    CourseUnit('DND 324', 'Practicals'),
  ],
};

// Diploma Midwifery Direct: same shape as Nursing Direct.
const _diplomaDirectMidwifery = <(int, int), List<CourseUnit>>{
  (1, 1): [
    CourseUnit('DMD 111', 'Anatomy and Physiology I and First Aid'),
    CourseUnit('DMD 112', 'Foundations of Nursing I, Sociology and Psychology'),
    CourseUnit('DMD 113', 'Guidance and Counselling and Basic Computer'),
    CourseUnit('DMD 114', 'Microbiology, Personal and Communal Health'),
    CourseUnit('DMD 115', 'Practicals'),
  ],
  (1, 2): [
    CourseUnit('DMD 121', 'Anatomy and Physiology II'),
    CourseUnit('DMD 122', 'Foundations of Nursing II'),
    CourseUnit('DMD 123', 'Pharmacology I'),
    CourseUnit('DMD 124', 'Community Health'),
    CourseUnit('DMD 125', 'Practicals'),
  ],
  (2, 1): [
    CourseUnit('DMD 211', 'Obstetrical Anatomy'),
    CourseUnit('DMD 212', 'Midwifery I'),
    CourseUnit('DMD 213', 'Gynaecology I and Reproductive Health I'),
    CourseUnit('DMD 214', 'Mental Health Nursing and Pharmacology II'),
    CourseUnit('DMD 215', 'Practicals'),
  ],
  (2, 2): [
    CourseUnit('DMD 221', 'Midwifery II'),
    CourseUnit('DMD 222', 'Paediatric Nursing I'),
    CourseUnit('DMD 223', 'Gynaecology II and Reproductive Health II'),
    CourseUnit('DMD 224', 'Tropical Medicine'),
    CourseUnit('DMD 225', 'Practicals'),
  ],
  (3, 1): [
    CourseUnit('DMD 311', 'Midwifery III'),
    CourseUnit('DMD 312', 'Applied Research and Teaching Methodology'),
    CourseUnit('DMD 313', 'Paediatric Nursing I and Palliative Care Nursing'),
    CourseUnit('DMD 314', 'Disaster Management, Occupational Health and Safety'),
    CourseUnit('DMD 315', 'Practicals'),
  ],
  (3, 2): [
    CourseUnit('DMD 321', 'Midwifery IV'),
    CourseUnit('DMD 322', 'Paediatric Nursing II'),
    CourseUnit('DMD 323', 'Health Services Management and Entrepreneurship'),
    CourseUnit('DMD 324', 'Practicals'),
  ],
};

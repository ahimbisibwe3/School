# UHPAB programs plan (plan only, not to be built yet)

Status: **planning.** Nothing here is built. The user wants this saved first;
the build comes later, as part of making a separate app for each school.

## 1. What this is

The app knows six programs today (`ProgramType` in
`lib/core/constants/academic_structure.dart`): certificate nursing and
midwifery, and diploma direct and extension for nursing and midwifery. The
official Uganda Health Professionals Assessment Board (UHPAB) list, from
uhpab.go.ug, has **9 certificate programs and 35 diploma, higher diploma and
advanced diploma programs: 44 in all.** The user needs all of them. Names,
codes and lengths below are copied from the UHPAB site as printed; **keep the
codes exactly as printed**, even where they look inconsistent (for example ORD
for the diploma and DOR for the higher diploma in Ear, Nose, Throat).

## 2. Decisions already made (do not reopen without asking)

1. "Extension" exists for **nursing and midwifery only**. Every other program is a
   single track.
2. A year can have an odd number of semesters, so a program's shape is a map of
   year to semester count, never "two per year" (the app already works this way).
3. UHPAB codes are kept as printed.
4. Higher diplomas follow a diploma. Entry requirements are stored as data (see
   section 5), not coded into screens.
5. All 44 programs go in, not a chosen few.
6. A separate app is built per school after this, so each school chooses which of
   the 44 it teaches (section 5, step 3). Nothing here is built now.

## 3. Semester shapes

Length decides the shape. This is already how the app defines its six tracks.

| Length | Semesters | Shape (year: semesters) |
|---|---|---|
| 3 years | 6 | `{1:2, 2:2, 3:2}` |
| 2.5 years | 5 | `{1:2, 2:2, 3:1}` (year 3 is a half year) |
| 2 years | 4 | `{1:2, 2:2}` |
| 1.5 years | 3 | `{1:2, 2:1}` (year 2 is a half year) |
| 1 year | 2 | `{1:2}` |

## 4. The catalogue

### Certificate programs (9)

| Code | Name | Length | Semesters | Shape |
|---|---|---|---|---|
| CM | Certificate in Midwifery | 2.5 yrs | 5 | `{1:2, 2:2, 3:1}` |
| CN | Certificate in Nursing | 2.5 yrs | 5 | `{1:2, 2:2, 3:1}` |
| CMHN | Certificate in Mental Health Nursing | 2.5 yrs | 5 | `{1:2, 2:2, 3:1}` |
| CEC | Certificate in Emergency Care | 2 yrs | 4 | `{1:2, 2:2}` |
| CEH | Certificate in Environmental Health Sciences | 2 yrs | 4 | `{1:2, 2:2}` |
| CLT | Certificate in Medical Laboratory Techniques | 2 yrs | 4 | `{1:2, 2:2}` |
| CMR | Certificate in Medical Records and Health Informatics | 2 yrs | 4 | `{1:2, 2:2}` |
| CTA | Certificate in Medical Theatre Techniques | 2 yrs | 4 | `{1:2, 2:2}` |
| CPH | Certificate in Pharmacy | 2 yrs | 4 | `{1:2, 2:2}` |

### Diploma, higher diploma and advanced diploma programs (35)

| Code | Name | Group | Length | Semesters | Shape |
|---|---|---|---|---|---|
| DMHN | Diploma in Mental Health Nursing | Nursing and midwifery | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| DMHNE | Diploma in Mental Health Nursing-Extension | Nursing and midwifery | 1.5 yrs | 3 | `{1:2, 2:1}` |
| DN | Diploma in Nursing | Nursing and midwifery | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| DNE | Diploma in Nursing-Extension | Nursing and midwifery | 1.5 yrs | 3 | `{1:2, 2:1}` |
| DM | Diploma in Midwifery | Nursing and midwifery | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| DME | Diploma in Midwifery-Extension | Nursing and midwifery | 1.5 yrs | 3 | `{1:2, 2:1}` |
| DPCHN | Diploma in Paediatric and Child Health Nursing | Nursing and midwifery | 1.5 yrs | 3 | `{1:2, 2:1}` |
| DCCN | Diploma in Critical Care Nursing | Nursing and midwifery | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| DPHN | Diploma in Public Health Nursing | Nursing and midwifery | 1 yr | 2 | `{1:2}` |
| ADPCN | Advanced Diploma in Palliative Care Nursing | Nursing and midwifery | 1 yr | 2 | `{1:2}` |
| DCM | Diploma in Clinical Medicine and Community Health | Clinical and medical | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| DCO | Diploma in Clinical Ophthalmology | Clinical and medical | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| DCP | Diploma in Clinical Psychiatry | Clinical and medical | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| DDT | Diploma in Dental Technology | Pharmacy, dental and theatre | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| ORD | Diploma in Ear, Nose, Throat, Head & Neck Surgery | Clinical and medical | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| DEH | Diploma in Environmental Health Sciences | Public and environmental health | 2 yrs | 4 | `{1:2, 2:2}` |
| DHP | Diploma in Health Promotion and Education | Public and environmental health | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| ENTO | Diploma in Medical Entomology and Parasitology | Laboratory and diagnostics | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| MLT | Diploma in Medical Laboratory Technology | Laboratory and diagnostics | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| DMR | Diploma in Medical Radiography | Laboratory and diagnostics | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| DEC | Diploma in Emergency Care | Clinical and medical | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| MER | Diploma in Medical Records and Health Informatics | Records and informatics | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| DOT | Diploma in Occupational Therapy | Rehabilitation | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| OPM | Diploma in Orthopaedic Medicine | Clinical and medical | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| OTD | Diploma in Orthopaedic Technology | Rehabilitation | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| PHA | Diploma in Pharmacy | Pharmacy, dental and theatre | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| DPT | Diploma in Physiotherapy | Rehabilitation | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| PHD | Diploma in Public Health Dentistry | Pharmacy, dental and theatre | 3 yrs | 6 | `{1:2, 2:2, 3:2}` |
| DAN | Higher Diploma in Anaesthesia | Higher diplomas | 2 yrs | 4 | `{1:2, 2:2}` |
| DEA | Higher Diploma in Audiology | Higher diplomas | 2 yrs | 4 | `{1:2, 2:2}` |
| HCO | Higher Diploma in Clinical Ophthalmology | Higher diplomas | 1 yr | 2 | `{1:2}` |
| HDP | Higher Diploma in Clinical Psychiatry (Mental Health) | Higher diplomas | 2 yrs | 4 | `{1:2, 2:2}` |
| DOR | Higher Diploma in Ear, Nose, Throat, Head & Neck Surgery | Higher diplomas | 2 yrs | 4 | `{1:2, 2:2}` |
| DLM | Higher Diploma in Health Leadership & Management | Higher diplomas | 1 yr | 2 | `{1:2}` |
| HPE | Higher Diploma in Health Promotion and Education | Higher diplomas | 1 yr | 2 | `{1:2}` |

Notes:

- **Mapping to the six programs the app has now** (existing records must not
  change): `certificateMidwifery` = CM, `certificateNursing` = CN,
  `diplomaDirectNursing` = DN, `diplomaDirectMidwifery` = DM,
  `diplomaExtensionNursing` = DNE, `diplomaExtensionMidwifery` = DME. The
  school's own circular heading "DND" is the direct nursing program (DN).
- DMHNE (Mental Health Nursing-Extension) is printed by UHPAB as an extension,
  so it is the extension track of DMHN. DPCHN (Paediatric and Child Health
  Nursing, 1.5 years) is **not** labelled an extension on the site; treat it as
  its own single-track program with the 1.5-year shape.
- "Higher Diploma" and "Advanced Diploma" programs are post-diploma. Their codes
  start with D or H, which is UHPAB's choice, not a rule.

## 5. How to build it (phases, in order, later)

1. **Catalogue as data.** One file, `lib/core/constants/uhpab_programs.dart`,
   holds the table above: code, name, level (certificate, diploma, higher or
   advanced diploma), group, length, semester shape, optional `extensionOf`
   (for DNE, DME and DMHNE), optional `entryFrom` (list of program codes).
   Tests: codes are unique, semesters match the length, the six legacy programs
   keep their exact current shape.
2. **Program id instead of a closed enum.** `ProgramType` is used in about 54
   files and is stored as a string in Firestore (`programType`), so the stored
   data does not have to change. Introduce a program id: the six legacy names
   stay valid forever and map to their UHPAB codes; every new program is stored
   by its UHPAB code as printed. Do this as a pure move first (same behaviour,
   same tests), then add the new programs. Class keys like
   `diplomaDirectNursing_Y1S2` keep working; `CircularClass.parseKey`, the
   Worker's `candidateKeys` and `circularKeysFor` look programs up in the
   catalogue instead of the enum.
3. **Programs per school.** A settings record lists which of the 44 the school
   teaches. Pickers (admissions, intakes, structure, fee circular classes)
   show only those. Set by the Director and Principal.
4. **Subjects per program.** The existing course catalogue (DNE 111 and so on)
   covers nursing and midwifery only. Each school adds subjects for the other
   programs; nothing is pre-filled.
5. **Progression.** `entryFrom` lets admissions check that a higher diploma
   student holds a suitable diploma. Not enforced until the user confirms the
   list for each program.
6. **Per-school app.** Build configuration (name, logo, UHPAB codes, enabled
   programs) per school. This is its own plan.

## 5b. Admission changes (mostly entry requirements)

Admissions today assume nursing and midwifery. These places change when the
44 programs go in:

1. **Entry requirement text.** `entryRequirement(ProgramType)` in
   `lib/data/models/admission.dart` is a switch with one fixed sentence per
   track (certificate: "UCE science passes"; direct diploma: "UACE principal pass
   in Biology"; extension: "UNMC registration and 2 years of practice"). It is
   shown on the apply screen (`apply_steps.dart`). It becomes data on each
   catalogue program: `entry` (the sentence shown to applicants) and, where
   useful, `entryFrom` (the diplomas that feed a higher diploma). Defaults by
   level until the user supplies the real wording per program: certificate =
   UCE passes; diploma = UACE; higher or advanced diploma = a related
   diploma. The six existing programs keep their current sentences word for word.
2. **Programs offered to applicants.** The programme list on the form (and the
   Worker's `PROGRAMMES` in `worker/src/admissions_form.js`, which must match
   the app) shows only the programs the school has enabled, and the Worker
   checks the choice against the same list.
3. **Subject grades.** The form demands grades in five core subjects (Biology,
   Chemistry, Physics, Mathematics, English), in `kCoreSubjects` and the
   Worker's `CORE_SUBJECTS`. That suits nursing, midwifery and most health
   programs but not necessarily all 44. Each program gets its own list of
   required subjects (default: the current five), and a higher diploma
   applicant is asked for their diploma (name, awarding body, year) instead of
   or as well as UACE grades. The Worker checks the same lists.
4. **Prior qualification.** New optional fields for higher and advanced
   diplomas: the diploma held, the institution, year, and a certificate or
   transcript upload. Admission checks `entryFrom` against it; the Registrar
   confirms it by eye at first and the app enforces it only after the user
   confirms the rules (section 5, step 5).
5. **Extension entry** keeps its current rule (UNMC registration and two years
   of practice) and applies to the nursing and midwifery extension programs
   only (DNE, DME, DMHNE).
6. **Admission letter requirements.** The letter's `requirements` text comes
   from the Registrar's saved template. Templates become per program (or per
   level) so a pharmacy letter does not list nursing items. The fee circular's
   requirements in kind (gloves, brooms) already come per class block, so they
   follow the new programs without change.
7. **Application PDF and status screens** print the programme names and
   requirements through `programmeLabel`, so they follow the catalogue once
   it replaces the enum.

Open: the exact entry wording and required subjects for each of the 44
programs. The plan ships defaults by level; the user supplies the real ones.

## 6. Risks

- The enum change touches about 54 files. It must be a pure move first, with the
  analyzer output and tests unchanged, and only then new programs.
- Firestore rules check `programType is string` today, not a fixed list. Keep it
  that way; the catalogue lives in the app and Worker, not in the rules.
- A program's shape must never change once students are in it, because fee
  records and circular class keys depend on year and semester numbers.

## 7. Open questions

- Exact entry rule for each higher or advanced diploma (which diplomas feed it).
- Whether DMHNE (extension) stays as printed, or mental health nursing
  extension is treated like the other extensions.
- Whether 1-year programs (DPHN, ADPCN, HCO, DLM, HPE) run as one year of two
  semesters, as the UHPAB site shows.

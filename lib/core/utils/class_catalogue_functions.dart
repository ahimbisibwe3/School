part of 'class_catalogue.dart';

CourseSeries seriesOf(ProgramType type) => switch (type) {
      ProgramType.diplomaExtensionMidwifery ||
      ProgramType.diplomaExtensionNursing =>
        CourseSeries.extension,
      ProgramType.diplomaDirectMidwifery ||
      ProgramType.diplomaDirectNursing =>
        CourseSeries.direct,
      ProgramType.certificateMidwifery ||
      ProgramType.certificateNursing =>
        CourseSeries.certificate,
    };

/// "Nursing" or "Midwifery".
String courseOf(ProgramType type) =>
    type.name.endsWith('Midwifery') ? 'Midwifery' : 'Nursing';

String setLabel(num set) =>
    set == set.truncate() ? '${set.truncate()}' : '$set';

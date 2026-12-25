import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/staff_access.dart';
import '../../../data/repositories/student_bio_repository.dart';
import '../../../data/models/office_alert.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/staff/student_contact_card.dart';
import '../../../widgets/forms/app_text_field.dart';
import '../../../widgets/forms/date_field.dart';
import '../../../core/utils/admission_number.dart';
import '../../../data/services/admission_api.dart';
import '../admissions/admission_detail_screen.dart';
import 'official_photo.dart';

part 'student_bio_screen_run.dart';
part 'student_bio_screen_rows.dart';

/// One student's bio data, opened from the Students screen.
class StudentBioScreen extends StatefulWidget {
  /// bioKey or payment code.
  final String bioKey;

  /// Who this is, for the heading.
  final String label;

  const StudentBioScreen({
    super.key,
    required this.bioKey,
    required this.label,
  });

  @override
  State<StudentBioScreen> createState() => _StudentBioScreenState();
}

class _StudentBioScreenState extends State<StudentBioScreen> {
  static const _labels = {
    'dateOfBirth': 'Date of birth',
    'district': 'Home district',
    'village': 'Village',
    'primarySchool': 'Primary school attended',
    'secondarySchool': 'Secondary school attended',
  };

  final _repository = StudentBioRepository();
  final _formKey = GlobalKey<FormState>();
  final _fields = {
    for (final f in StudentBioRepository.fields) f: TextEditingController(),
  };

  /// Block saving before load, or blanks overwrite.
  bool _loaded = false;
  String? _note;
  AppFailure? _error;
  bool _busy = false;
  bool _findingApplication = false;

  /// A photo picked, or taken off, and held until Save.
  Uint8List? _photo;
  bool _photoRemoved = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The Registrar and the Bursar edit personal info; the Principal views it.
    final access = StaffAccess.of(context);
    final canEdit = access.canEditStudentBio || access.isBursarDuty;
    return Scaffold(
      appBar: AppBar(title: const Text('Student bio data')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _bioRows(context, canEdit),
          ),
        ),
      ),
    );
  }
}

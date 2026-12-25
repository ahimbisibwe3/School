import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/result_pdf.dart';
import '../../../core/utils/save_file.dart';
import '../../../core/utils/admission_number.dart';
import '../../../core/constants/user_role.dart';
import '../../../providers/auth_provider.dart';
import '../../../data/models/coursework.dart';
import '../../../data/models/result_document.dart';
import '../../../data/models/result_document_json.dart';
import '../../../data/models/school_bio.dart';
import '../../../data/models/signed_document.dart';
import '../../../data/models/student_record.dart';
import '../../../data/models/uhpab.dart';
import '../../../data/repositories/coursework_repository.dart';
import '../../../data/repositories/document_template_repository.dart';
import '../../../data/repositories/school_repository.dart';
import '../../../data/repositories/signed_document_repository.dart';
import '../../../data/repositories/student_bio_repository.dart';
import '../../../core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import '../../../data/repositories/uhpab_repository.dart';
import '../../../data/repositories/student_reentry_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../data/models/staff_account.dart';

part 'result_document_form.dart';
part 'result_document_actions.dart';
part 'result_document_form_build_form.dart';
part 'result_document_form_build_section.dart';
part 'result_document_screen_fill.dart';
part 'result_document_screen_keep_for_signing.dart';

/// Prepare, edit and save a result PDF, or keep it for signing. With
/// [existing] it edits a document already kept for signing instead.
class ResultDocumentScreen extends StatefulWidget {
  final StudentRecord? student;
  final SignedDocument? existing;
  const ResultDocumentScreen({super.key, this.student, this.existing})
      : assert(student != null || existing != null);

  @override
  State<ResultDocumentScreen> createState() => _ResultDocumentScreenState();
}

class _ResultDocumentScreenState extends State<ResultDocumentScreen> {
  final _templates = DocumentTemplateRepository();

  /// Saving the school template is the Registrar's alone (rules); anyone who
  /// may open this screen can still edit the wording and save a PDF.
  late final bool _canSaveTemplate =
      context.read<AuthProvider>().resolvedRole == UserRole.registrar;
  List<CourseworkEntry> _coursework = [];
  List<UhpabUnit> _uhpab = [];

  /// One line for each move of this person between admission numbers.
  List<String> _history = [];
  DocumentTemplate? _template;

  /// Supplies the accreditation line.
  SchoolBio _school = const SchoolBio();
  ResultDocument? _document;

  /// The year and semester of a result slip, or null for a transcript.
  (int, int)? _only;

  /// Whether anything has been typed since the document was filled in.
  bool _edited = false;

  /// Counts refills, so that the form fields take the new text.
  int _version = 0;
  AppFailure? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final document = _document;
    return PopScope(
      canPop: !_edited,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmDiscard() && mounted) navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.existing == null
              ? 'Slip and transcript'
              : 'Edit document'),
        ),
        body: _error != null
            ? AppErrorDisplay(failure: _error!, onRetry: _load)
            : document == null
                ? const AppLoadingIndicator()
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: _buildForm(document),
                  ),
        bottomNavigationBar: document == null || _error != null
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _savePdf,
                          icon: const AppIcon(AppIcons.pageFacingUp),
                          label: const Text('Save PDF'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _busy ? null : _keepForSigning,
                          icon: const Icon(Icons.draw),
                          label: Text(widget.existing == null
                              ? 'Keep for signing'
                              : 'Save changes'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

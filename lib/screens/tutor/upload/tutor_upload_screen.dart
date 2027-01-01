import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/content_types.dart';
import '../../../core/constants/upload_rules.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/subject.dart';
import '../../../data/models/tutor_assignment.dart';
import '../../../data/repositories/tutor_repository.dart';
import '../../../data/services/storage_service.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/content_provider.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/upload_progress_indicator.dart';
import '../../../widgets/forms/app_text_field.dart';
import 'section_label.dart';
import 'category_picker.dart';
import 'file_picker_button.dart';
import 'file_preview_card.dart';

part 'tutor_upload_actions.dart';
part 'tutor_upload_actions_upload.dart';
part 'tutor_upload_screen_load_assignment.dart';
part 'tutor_upload_screen_form_children.dart';
part 'tutor_upload_screen_submit_children.dart';

/// Upload a file into a subject; the repository checks assignment. Shows
/// progress.
class TutorUploadScreen extends StatefulWidget {
  const TutorUploadScreen({super.key});

  @override
  State<TutorUploadScreen> createState() => _TutorUploadScreenState();
}

class _TutorUploadScreenState extends State<TutorUploadScreen> {
  final _descriptionController = TextEditingController();
  final _storageService = StorageService();

  final _categoryController = TextEditingController();
  File? _selectedFile;
  String? _fileName;
  String? _fileExtension;
  int? _fileSizeBytes;
  AppFailure? _localError;
  AppFailure? _uploadError;

  bool _isSubmitting = false;

  // Own assignment, for topic choices; null until loaded.
  TutorAssignment? _assignment;
  bool _assignmentRequested = false;
  String? _topic;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadAssignment();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  // --- Pick and validate ---

  // --- Upload ---

  // --- Build ---

  @override
  Widget build(BuildContext context) {
    final subject = _resolveSubject();
    final contentProvider = context.watch<ContentProvider>();

    // Progress replaces the form during upload.
    if (contentProvider.isUploading && _isSubmitting) {
      return Scaffold(
        appBar: AppBar(title: Text(subject?.name ?? 'Upload')),
        body: UploadProgressIndicator(
          progress: contentProvider.uploadProgress,
          totalBytes: _fileSizeBytes ?? 0,
          fileName: _fileName ?? '',
          onCancel: null, // cancelling is not supported yet
        ),
      );
    }

    if (subject == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Upload')),
        body: const AppErrorDisplay(
          failure: UnknownFailure(
            'No subject selected. Please go back and choose a subject '
            'from your dashboard.',
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(subject.name)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ..._categoryChildren(subject),
            ..._fileChildren(),
            ..._submitChildren(),
          ],
        ),
      ),
    );
  }
}

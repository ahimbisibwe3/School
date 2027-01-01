import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/common/app_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/upload_rules.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/staff_access.dart';
import '../../data/services/student_name_guard.dart';
import '../../data/models/public_post.dart';
import '../../data/repositories/public_post_repository.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_error_display.dart';
import 'public_post_widgets.dart';

part 'public_compose_actions.dart';
part 'public_compose_actions_submit.dart';
part 'public_compose_form_children.dart';
part 'public_compose_extra_children.dart';

/// New post, live at once. Video and audio go as links.
class PublicComposeScreen extends StatefulWidget {
  const PublicComposeScreen({super.key});

  @override
  State<PublicComposeScreen> createState() => _PublicComposeScreenState();
}

class _PublicComposeScreenState extends State<PublicComposeScreen> {
  final _repository = PublicPostRepository();
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _mediaController = TextEditingController();
  static const _maxFiles = 10;
  final List<PostFile> _files = [];
  int _uploading = 0; // which file is being sent
  String? _fileError;

  PublicCategory _category = PublicCategory.announcement;
  DateTime? _eventDate;
  bool _submitting = false;
  AppFailure? _error;
  String? _dateError;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _mediaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('New public post')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ..._introChildren(),
              ..._detailChildren(context),
              ..._attachmentChildren(context),
              ..._submitChildren(auth),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/services.dart' show rootBundle;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/result_pdf.dart';
import '../../../core/utils/save_file.dart';
import '../../../data/models/circular.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/circular_class.dart';
import '../../../data/models/school_bio.dart';
import '../../../data/repositories/school_repository.dart';
import '../../../data/repositories/circular_repository.dart';
import 'circular_action.dart';
import 'circular_class_screen.dart';
import 'student_options.dart';
import 'wording_fields.dart';
import 'wording_form.dart';

part 'circular_editor_actions.dart';
part 'circular_editor_blocks.dart';
part 'circular_editor_download.dart';

/// One circular: wording and payment details, its class blocks, balances from
/// before, and publishing. A published circular opens read-only.
class CircularEditorScreen extends StatefulWidget {
  final String semester;

  const CircularEditorScreen({super.key, required this.semester});

  @override
  State<CircularEditorScreen> createState() => _CircularEditorScreenState();
}

class _CircularEditorScreenState extends State<CircularEditorScreen> {
  final _repository = CircularRepository();
  final _form = WordingForm();
  late final _circular = _repository.watchCircular(widget.semester);
  late final _classes = _repository.watchClasses(widget.semester);
  bool _filled = false;
  bool _busy = false;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Circular?>(
      stream: _circular,
      builder: (context, circular) => StreamBuilder<List<CircularClass>>(
        stream: _classes,
        builder: (context, classes) {
          final c = circular.data;
          if (c != null && !_filled) {
            _form.fill(c);
            _filled = true;
          }
          return Scaffold(
            appBar: AppBar(title: Text(c?.title ?? 'Circular')),
            body: c == null
                ? Center(
                    child: circular.connectionState == ConnectionState.waiting
                        ? const CircularProgressIndicator()
                        : const Text('This circular does not exist.'),
                  )
                : _body(context, c, classes.data ?? const []),
          );
        },
      ),
    );
  }
}

import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/circular_view_pdf.dart';
import '../../../core/utils/save_file.dart';
import '../../../data/models/circular_view.dart';
import '../../../data/models/school_bio.dart';
import '../../../data/repositories/school_repository.dart';
import '../../../widgets/common/action_stack.dart';

/// Download and print for the circular a student was given: the page itself
/// as a PDF, or the file the Bursar uploaded for him.
class CircularGetActions extends StatefulWidget {
  final CircularView view;
  final String code;
  final Future<Uint8List> Function()? fetchFile;

  const CircularGetActions(
    this.view, {
    required this.code,
    this.fetchFile,
    super.key,
  });

  @override
  State<CircularGetActions> createState() => _CircularGetActionsState();
}

class _CircularGetActionsState extends State<CircularGetActions> {
  bool _busy = false;

  String get _name {
    final file = widget.view.issued.file;
    return file?.name ?? 'circular_${widget.view.semester}.pdf';
  }

  Future<Uint8List> _bytes() async {
    if (widget.view.issued.isFile) return widget.fetchFile!();
    final logo = await rootBundle.load('assets/images/school_logo.jpg');
    SchoolBio? school;
    try {
      school = await SchoolRepository().fetchBio();
    } on AppFailure {
      // The letterhead falls back to the plain name.
    }
    return circularViewPdf(
      widget.view,
      code: widget.code,
      school: school,
      logo: logo.buffer.asUint8List(logo.offsetInBytes, logo.lengthInBytes),
    );
  }

  Future<void> _run(bool print) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await _bytes();
      if (!mounted) return;
      await (print
          ? openToPrint(context, _name, bytes)
          : saveToPhone(context, _name, bytes));
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not get the circular.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ActionStack(
    children: [
          FilledButton.icon(
            onPressed: _busy ? null : () => _run(false),
            icon: const Icon(Icons.download),
            label: const Text('Download'),
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _run(true),
            icon: const AppIcon(AppIcons.print),
            label: const Text('Print'),
          ),
        ],
      );
}

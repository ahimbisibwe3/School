import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/save_file.dart';
import '../../../data/models/admission.dart';
import '../../../data/services/admission_api.dart';
import '../../../widgets/common/app_error_display.dart';
import 'admit_applicant_screen.dart';
import 'interview_section.dart';
import 'open_student.dart';

part 'admission_detail_screen_load.dart';
part 'admission_detail_screen_reject.dart';
part 'admission_detail_screen_rows.dart';
part 'admission_detail_screen_decision.dart';
part 'admission_detail_screen_documents.dart';

/// Everything one applicant sent, with the photo and documents.
class AdmissionDetailScreen extends StatefulWidget {
  final AdmissionRecord record;

  /// Opened from the student's own screen: "Admitted as" is then plain text,
  /// so the two screens cannot be opened from each other without end.
  final bool openedFromStudent;

  const AdmissionDetailScreen({
    super.key,
    required this.record,
    this.openedFromStudent = false,
  });

  @override
  State<AdmissionDetailScreen> createState() => _AdmissionDetailScreenState();
}

class _AdmissionDetailScreenState extends State<AdmissionDetailScreen> {
  final _api = AdmissionApi();
  List<AdmissionFile> _documents = const [];
  Uint8List? _photo;
  late String _stage = widget.record.stage;
  late String _reason = widget.record.rejectionReason;
  bool _busy = false;

  /// A decision was saved, so the list should reload when this closes.
  bool _changed = false;
  AppFailure? _error;
  bool _loading = true;
  String? _saving;
  late String _interview = widget.record.interviewResult;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.record;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
      appBar: AppBar(title: Text(r.fullName)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_photo != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Image.memory(_photo!, height: 140),
              ),
            ..._applicationRows(r),
            InterviewSection(
              record: r,
              api: _api,
              onChanged: (result) => setState(() => _interview = result),
            ),
            ..._decisionButtons(r),
            ..._applicantRows(r),
            ..._documentList(),
          ],
        ),
      ),
      ),
    );
  }
}

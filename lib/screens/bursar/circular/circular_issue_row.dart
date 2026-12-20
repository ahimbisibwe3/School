import 'package:material_ui/material_ui.dart';

import '../../../data/models/circular_issue.dart';
import '../../../data/models/student_fee.dart';

enum IssueAct { give, upload, correct, correctFile, view, chooseClass }

/// One student on the "give circulars" screen: whether he has his circular,
/// and what can be done about it.
class CircularIssueRow extends StatelessWidget {
  final StudentFee fee;
  final CircularIssue? issue;
  final bool hasBlock;

  /// The class this student's circular is, or would be, in.
  final String? classLabel;
  final bool busy;
  final void Function(IssueAct) onAct;

  const CircularIssueRow({
    super.key,
    required this.fee,
    required this.issue,
    required this.hasBlock,
    required this.classLabel,
    required this.busy,
    required this.onAct,
  });

  String get _status {
    final i = issue;
    if (i == null) return hasBlock ? 'Not given yet' : 'Choose a class first';
    final kind = i.kind == IssueKind.file ? 'file' : 'built';
    final fixed = i.isCorrected ? ', corrected ${i.corrections.length}x' : '';
    return 'Given ($kind$fixed)';
  }

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(fee.name),
    subtitle: Text(
      [
        fee.paymentNumber,
        _status,
        if (classLabel != null) classLabel!,
      ].join(' · '),
    ),
    trailing: busy
        ? null
        : PopupMenuButton<IssueAct>(
            onSelected: onAct,
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: IssueAct.chooseClass,
                child: Text('Choose the class'),
              ),
              ...(issue == null
                  ? hasBlock
                        ? const [
                            PopupMenuItem(
                              value: IssueAct.give,
                              child: Text('Give the circular'),
                            ),
                            PopupMenuItem(
                              value: IssueAct.upload,
                              child: Text('Upload a picture or file'),
                            ),
                          ]
                        : const <PopupMenuItem<IssueAct>>[]
                  : const [
                      PopupMenuItem(
                        value: IssueAct.view,
                        child: Text('Open or print'),
                      ),
                      PopupMenuItem(
                        value: IssueAct.correct,
                        child: Text('Correct from the circular'),
                      ),
                      PopupMenuItem(
                        value: IssueAct.correctFile,
                        child: Text('Correct with a new file'),
                      ),
                    ]),
            ],
          ),
  );
}

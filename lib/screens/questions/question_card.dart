import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_typography.dart';
import '../../data/models/student_question.dart';
import '../../widgets/common/report_dialog.dart';

part 'question_card_question_list.dart';

/// One question and its answer, with room for a role's own actions.
class QuestionCard extends StatelessWidget {
  final StudentQuestion question;
  final Widget? leading;
  final String? title;
  final List<Widget> actions;

  const QuestionCard({
    super.key,
    required this.question,
    this.leading,
    this.title,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final q = question;
    final when = DateFormat.yMMMd().add_jm().format(q.createdAt);
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 12)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title ?? q.itemName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        [if (title != null) q.itemName, when].join(' · '),
                        style: AppTypography.caption(context),
                      ),
                    ],
                  ),
                ),
                if (q.removed) const Chip(label: Text('Removed')),
                IconButton(
                  tooltip: 'Report',
                  icon: const Icon(Icons.flag_outlined),
                  onPressed: () => reportContent(
                    context,
                    kind: 'question',
                    targetId: q.id,
                    excerpt: [q.text, if (q.answer != null) q.answer].join(' / '),
                    authorName: q.studentName,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(q.text),
            const SizedBox(height: 8),
            if (q.answer case final answer?)
              Text('${q.tutorName ?? 'Tutor'}: $answer')
            else
              Text('Not answered yet', style: AppTypography.caption(context)),
            if (actions.isNotEmpty) Wrap(spacing: 8, children: actions),
          ],
        ),
      ),
    );
  }
}


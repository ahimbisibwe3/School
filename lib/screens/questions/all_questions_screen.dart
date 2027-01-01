import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../core/utils/staff_access.dart';
import '../../data/models/student_question.dart';
import '../../data/repositories/question_repository.dart';
import 'question_card.dart';

/// Registrar side and Principal level see every question; the Registrar and
/// Principal level may remove an unsuitable one.
class AllQuestionsScreen extends StatefulWidget {
  const AllQuestionsScreen({super.key});

  @override
  State<AllQuestionsScreen> createState() => _AllQuestionsScreenState();
}

class _AllQuestionsScreenState extends State<AllQuestionsScreen> {
  late final _questions = QuestionRepository().watchAll();

  Future<void> _remove(StudentQuestion q) async {
    final messenger = ScaffoldMessenger.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove this question?'),
        content: const Text(
          'The student and tutors will no longer see it or its answer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (sure != true) return;
    try {
      await QuestionRepository().remove(q.id);
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final access = StaffAccess.of(context);
    final canRemove = access.isRegistrar || access.isPrincipalLevel;
    return Scaffold(
      appBar: AppBar(title: const Text('Student questions')),
      body: QuestionList(
        stream: _questions,
        empty: 'No questions yet.',
        itemBuilder: (q) => QuestionCard(
          question: q,
          title: q.studentName,
          actions: [
            if (canRemove && !q.removed)
              TextButton(
                onPressed: () => _remove(q),
                child: const Text('Remove'),
              ),
          ],
        ),
      ),
    );
  }
}

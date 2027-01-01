import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../data/models/content_item.dart';
import '../../data/repositories/question_repository.dart';
import 'question_card.dart';
import 'question_text_dialog.dart';

/// The student asks about one file.
Future<void> askAboutFile(BuildContext context, ContentItem item) async {
  final messenger = ScaffoldMessenger.of(context);
  final text = await questionTextDialog(
    context,
    title: 'Ask about ${item.fileName}',
    action: 'Send',
    maxLength: 500,
  );
  if (text == null) return;
  var message = 'Question sent.';
  try {
    await QuestionRepository().ask(item.id, text);
  } on AppFailure catch (e) {
    message = e.message;
  }
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

/// The student's questions in one subject, with the answers.
class MyQuestionsScreen extends StatefulWidget {
  final String admissionKey;
  final String subjectId;

  const MyQuestionsScreen({
    super.key,
    required this.admissionKey,
    required this.subjectId,
  });

  @override
  State<MyQuestionsScreen> createState() => _MyQuestionsScreenState();
}

class _MyQuestionsScreenState extends State<MyQuestionsScreen> {
  late final _questions = QuestionRepository()
      .watchMine(widget.admissionKey)
      .map((all) =>
          all.where((q) => q.subjectId == widget.subjectId).toList());

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('My questions')),
        body: QuestionList(
          stream: _questions,
          empty: 'Use the question button beside a file to ask about it.',
          itemBuilder: (q) => QuestionCard(
            question: q,
            actions: [
              if (!q.isOpen) const Chip(label: Text('Answered')),
            ],
          ),
        ),
      );
}

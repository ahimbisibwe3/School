import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../data/models/student_question.dart';
import '../../data/models/subject.dart';
import '../../data/repositories/question_repository.dart';
import '../../widgets/profile/profile_avatar.dart';
import 'question_card.dart';
import 'question_text_dialog.dart';

/// A tutor reads and answers the questions of one subject. Open ones first.
class TutorQuestionsScreen extends StatefulWidget {
  final Subject subject;
  const TutorQuestionsScreen({super.key, required this.subject});

  @override
  State<TutorQuestionsScreen> createState() => _TutorQuestionsScreenState();
}

class _TutorQuestionsScreenState extends State<TutorQuestionsScreen> {
  late final _questions = QuestionRepository()
      .watchForTutor(widget.subject.id)
      .map((all) => [
            ...all.where((q) => q.isOpen),
            ...all.where((q) => !q.isOpen),
          ])
      .asBroadcastStream();

  Future<void> _answer(StudentQuestion q) async {
    final messenger = ScaffoldMessenger.of(context);
    final text = await questionTextDialog(
      context,
      title: q.isOpen ? 'Answer' : 'Edit answer',
      action: 'Save',
      maxLength: 2000,
      initial: q.answer ?? '',
    );
    if (text == null) return;
    try {
      await QuestionRepository().answer(q.id, text);
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(title: Text('Questions · ${widget.subject.name}')),
      body: QuestionList(
        stream: _questions,
        empty: 'No questions yet.',
        itemBuilder: (q) => QuestionCard(
          key: ValueKey(q.id),
          question: q,
          title: q.studentName,
          leading: _AskerAvatar(questionId: q.id, name: q.studentName),
          actions: [
            if (q.isOpen || q.tutorId == uid)
              TextButton(
                onPressed: () => _answer(q),
                child: Text(q.isOpen ? 'Answer' : 'Edit answer'),
              ),
          ],
        ),
      ),
    );
  }
}

class _AskerAvatar extends StatefulWidget {
  final String questionId;
  final String name;
  const _AskerAvatar({required this.questionId, required this.name});

  @override
  State<_AskerAvatar> createState() => _AskerAvatarState();
}

class _AskerAvatarState extends State<_AskerAvatar> {
  late final Future<Uint8List?> _photo =
      QuestionRepository().photo(widget.questionId);

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
        future: _photo,
        builder: (_, snapshot) {
          final photo = snapshot.data;
          return CircleAvatar(
            backgroundImage: photo == null ? null : MemoryImage(photo),
            child: photo == null ? Text(initialsOf(widget.name)) : null,
          );
        },
      );
}

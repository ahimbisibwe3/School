part of 'question_card.dart';

/// A list of questions from a live query.
class QuestionList extends StatelessWidget {
  final Stream<List<StudentQuestion>> stream;
  final String empty;
  final Widget Function(StudentQuestion) itemBuilder;

  const QuestionList({
    super.key,
    required this.stream,
    required this.empty,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) => StreamBuilder<List<StudentQuestion>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load the questions.'));
          }
          final questions = snapshot.data;
          if (questions == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (questions.isEmpty) return Center(child: Text(empty));
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [for (final q in questions) itemBuilder(q)],
          );
        },
      );
}

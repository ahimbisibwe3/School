part of 'class_dates_card.dart';

/// The reporting date, time and note of one class.
class ClassDatesCard extends StatefulWidget {
  final String semester;
  final CircularClass block;
  final CircularDates? saved;
  final CircularRepository repository;

  const ClassDatesCard({
    super.key,
    required this.semester,
    required this.block,
    required this.saved,
    required this.repository,
  });

  @override
  State<ClassDatesCard> createState() => _ClassDatesCardState();
}

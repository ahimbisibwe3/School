part of 'release_report_screen.dart';

/// One line of the report: a name and a number (a record) or a name and a
/// text (a value) that he can change, remove or add.
class _FigureLine {
  final TextEditingController name;
  final TextEditingController value;
  final bool isText;

  _FigureLine(String name, Object? value, {this.isText = false})
      : name = TextEditingController(text: name),
        value = TextEditingController(text: value?.toString() ?? '');

  void dispose() {
    name.dispose();
    value.dispose();
  }
}

/// A period the school's calendar offers to start from.
typedef _Window = ({String label, DateTime from, DateTime? to});

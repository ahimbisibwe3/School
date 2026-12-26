import 'package:material_ui/material_ui.dart';
import '../common/app_icon.dart';

/// The one search box for finding a student by any credential. It filters as
/// the person types; the clear button empties it.
class StudentSearchBar extends StatefulWidget {
  final ValueChanged<String> onChanged;
  final String initialQuery;

  const StudentSearchBar({
    super.key,
    required this.onChanged,
    this.initialQuery = '',
  });

  @override
  State<StudentSearchBar> createState() => _StudentSearchBarState();
}

class _StudentSearchBarState extends State<StudentSearchBar> {
  late final _controller = TextEditingController(text: widget.initialQuery);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: TextField(
        controller: _controller,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          labelText: 'Search any detail',
          hintText: 'Name, number, code, parent, phone, set…',
          prefixIcon: _controller.text.isEmpty
              ? const AppIcon(AppIcons.magnifyingGlassTiltedLeft)
              : null,
          suffixIcon: _controller.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear),
                  tooltip: 'Clear',
                  onPressed: () {
                    _controller.clear();
                    widget.onChanged('');
                    setState(() {});
                  },
                ),
        ),
        onChanged: (value) {
          widget.onChanged(value);
          setState(() {});
        },
      ),
    );
  }
}

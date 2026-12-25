import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import '../../../core/constants/position_suggestions.dart';
import '../../../widgets/common/auth_scaffold.dart';

/// First step of Create account: search the list, scroll it, and tap a
/// position. "Other" stays at the bottom for a title that is not listed.
class PositionPicker extends StatefulWidget {
  final List<String> positions;
  final String otherLabel;
  final ValueChanged<String> onSelected;

  const PositionPicker({
    super.key,
    required this.positions,
    required this.otherLabel,
    required this.onSelected,
  });

  @override
  State<PositionPicker> createState() => _PositionPickerState();
}

class _PositionPickerState extends State<PositionPicker> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Widget _card(String title, {String? subtitle, IconData? icon}) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: Icon(icon ?? Icons.badge_outlined, color: Colors.white),
          title: Text(title),
          subtitle: subtitle == null
              ? null
              : Text(
                  subtitle,
                  style: TextStyle(color: AuthScaffold.cardSubtitle),
                ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => widget.onSelected(title),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final matches = filterPositions(widget.positions, _search.text);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Choose your position. The Principal or Deputy approves you '
          'before you can sign in.',
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _search,
          decoration: const InputDecoration(
            labelText: 'Search positions',
            prefixIcon: AppIcon(AppIcons.magnifyingGlassTiltedLeft),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        for (final p in matches) _card(p),
        if (matches.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('No match. Choose Other and type your job title.'),
          ),
        _card(
          widget.otherLabel,
          subtitle: 'Not in the list? Type your own job title.',
          icon: Icons.edit_outlined,
        ),
      ],
    );
  }
}

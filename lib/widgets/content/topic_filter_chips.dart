import 'package:material_ui/material_ui.dart';
import '../../data/models/content_item.dart';

/// The filter value for "files with no topic".
const String kNoTopicFilter = '';

/// null = all; [kNoTopicFilter] = no topic; else a topic.
bool matchesTopicFilter(ContentItem item, String? filter) {
  if (filter == null) return true;
  if (filter == kNoTopicFilter) return item.topic == null;
  return item.topic == filter;
}

/// Topic chips; filters on device.
class TopicFilterChips extends StatelessWidget {
  final List<String> topics;
  final String? active;
  final ValueChanged<String?> onChanged;

  const TopicFilterChips({
    super.key,
    required this.topics,
    required this.active,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, String? value) => Padding(
          padding: const EdgeInsets.only(right: 6),
          child: ChoiceChip(
            label: Text(label),
            selected: active == value,
            onSelected: (_) => onChanged(value),
          ),
        );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          chip('All topics', null),
          for (final t in topics) chip(t, t),
          chip('No topic', kNoTopicFilter),
        ],
      ),
    );
  }
}

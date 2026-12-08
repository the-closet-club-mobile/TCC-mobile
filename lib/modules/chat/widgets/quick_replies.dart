import 'package:material_ui/material_ui.dart';

const List<String> chatQuickReplies = [
  'Still available?',
  'Is price negotiable?',
  'Does it fit true to size?',
  'Can we meet today?',
  'Thank you!',
];

/// Horizontal row of one-tap messages shown above the composer.
class QuickReplies extends StatelessWidget {
  final ValueChanged<String> onSelected;
  final bool enabled;

  const QuickReplies({
    super.key,
    required this.onSelected,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: chatQuickReplies.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final text = chatQuickReplies[i];
          return ActionChip(
            label: Text(text),
            onPressed: enabled ? () => onSelected(text) : null,
          );
        },
      ),
    );
  }
}

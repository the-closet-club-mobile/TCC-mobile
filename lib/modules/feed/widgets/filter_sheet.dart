import 'package:material_ui/material_ui.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';
import 'package:the_closet_club_mobile/modules/feed/models/feed_filters.dart';

class FilterSheet extends StatefulWidget {
  final FeedFilters initial;

  const FilterSheet({super.key, required this.initial});

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late final Set<String> _sizes = {...widget.initial.sizes};
  late final Set<String> _conditions = {...widget.initial.conditions};
  late final Set<String> _offers = {...widget.initial.offers};

  Widget _group(String title, Map<String, String> choices, Set<String> picked) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final e in choices.entries)
              FilterChip(
                label: Text(e.value),
                selected: picked.contains(e.key),
                selectedColor: AppColors.sand,
                checkmarkColor: AppColors.ink,
                onSelected: (on) => setState(() {
                  if (on) {
                    picked.add(e.key);
                  } else {
                    picked.remove(e.key);
                  }
                }),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Filters', style: Theme.of(context).textTheme.headlineSmall),
            _group('Size', sizeChoices, _sizes),
            _group('Condition', conditionChoices, _conditions),
            _group('Offer', offerChoices, _offers),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() {
                      _sizes.clear();
                      _conditions.clear();
                      _offers.clear();
                    }),
                    child: const Text('Clear'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.ink),
                    onPressed: () => Navigator.pop(
                      context,
                      widget.initial.copyWith(
                        sizes: _sizes,
                        conditions: _conditions,
                        offers: _offers,
                      ),
                    ),
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
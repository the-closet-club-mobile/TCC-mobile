import 'package:material_ui/material_ui.dart';
import 'package:the_closet_club_mobile/modules/chat/models/place.dart';
import 'package:the_closet_club_mobile/modules/chat/services/chat_service.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';

const List<(String, String)> _categories = [
  ('', 'All'),
  ('stasiun', 'Station'),
  ('minimarket', 'Convenience Store'),
  ('halte', 'Bus Stop'),
];

/// Searches places and pops with the [Place] the user picks.
class LocationSheet extends StatefulWidget {
  final ChatService service;
  final int conversationId;

  const LocationSheet({
    super.key,
    required this.service,
    required this.conversationId,
  });

  @override
  State<LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<LocationSheet> {
  final TextEditingController _controller = TextEditingController();
  String _category = '';
  List<Place> _results = [];
  bool _loading = false;
  bool _searched = false;
  String? _fieldError;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _controller.text.trim();
    if (query.isEmpty) {
      setState(() => _fieldError = 'Type a place name first.');
      return;
    }
    setState(() {
      _fieldError = null;
      _error = null;
      _loading = true;
    });
    try {
      final places = await widget.service.searchPlaces(
        widget.conversationId,
        query,
        category: _category,
      );
      if (!mounted) return;
      setState(() {
        _results = places;
        _searched = true;
        _loading = false;
      });
    } on ChatException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Send location',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _search(),
                      decoration: InputDecoration(
                        hintText: 'e.g. Fasilkom UI or Depok Baru Station',
                        errorText: _fieldError,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _loading ? null : _search,
                    child: const Text('Search'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final (value, label) in _categories)
                    ChoiceChip(
                      label: Text(label),
                      selected: _category == value,
                      onSelected: (_) => setState(() => _category = value),
                    ),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _results.isEmpty
                  ? Center(
                      child: Text(
                        _searched
                            ? 'Place not found'
                            : 'Search for a meeting place',
                      ),
                    )
                  : ListView.builder(
                      itemCount: _results.length,
                      itemBuilder: (context, i) {
                        final place = _results[i];
                        return ListTile(
                          leading: const Icon(Icons.location_on_outlined),
                          title: Text(
                            place.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            place.address,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Text('Send'),
                          onTap: () => Navigator.of(context).pop(place),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

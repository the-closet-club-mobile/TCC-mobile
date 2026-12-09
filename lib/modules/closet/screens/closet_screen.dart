import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/modules/closet/models/clothing.dart';
import 'package:the_closet_club_mobile/modules/closet/screens/clothing_detail_screen.dart';
import 'package:the_closet_club_mobile/modules/closet/screens/clothing_form_screen.dart';
import 'package:the_closet_club_mobile/modules/closet/services/closet_service.dart';
import 'package:the_closet_club_mobile/modules/closet/widgets/clothing_card.dart';

class ClosetScreen extends StatefulWidget {
  const ClosetScreen({super.key});

  @override
  State<ClosetScreen> createState() => _ClosetScreenState();
}

class _ClosetScreenState extends State<ClosetScreen>
    with WidgetsBindingObserver {
  /// How often the list quietly re-checks the server for changes.
  static const _pollInterval = Duration(seconds: 10);

  late final ClosetService _service;
  final TextEditingController _search = TextEditingController();
  List<Clothing> _items = [];
  String _status = ''; // '' = All
  String _query = ''; // last submitted search; the text field may be ahead of it
  bool _loading = true;
  bool _fetching = false;
  bool _appActive = true;
  int _loadVersion = 0;
  Timer? _poller;
  String? _error;
  bool _needsLogin = false;

  @override
  void initState() {
    super.initState();
    _service = ClosetService(context.read<CookieRequest>());
    WidgetsBinding.instance.addObserver(this);
    _load();
    _poller = Timer.periodic(_pollInterval, (_) {
      if (!mounted || !_appActive || _loading || _fetching) return;
      // Skip while the detail or form screen is open on top of this one.
      if (ModalRoute.of(context)?.isCurrent != true) return;
      _load(silent: true);
    });
  }

  @override
  void dispose() {
    _poller?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _search.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    if (_appActive && mounted) _load(silent: true); // catch up after returning
  }

  /// Cheap fingerprint so a silent refresh only rebuilds when something changed.
  String _signature(List<Clothing> items) => items
      .map((i) =>
          '${i.id}|${i.name}|${i.photo}|${i.size}|${i.condition}|${i.status}|${i.lockReason}')
      .join(';');

  /// [silent] refreshes in the background: no spinner, and a brief network
  /// failure keeps the data already on screen instead of showing an error.
  Future<void> _load({bool silent = false}) async {
    if (silent && _fetching) return;
    final version = ++_loadVersion;
    _fetching = true;
    if (!silent) {
      setState(() {
        _query = _search.text;
        _loading = true;
        _error = null;
        _needsLogin = false;
      });
    }
    try {
      final items = await _service.fetchItems(q: _query, status: _status);
      if (!mounted || version != _loadVersion) return;
      final changed = _loading ||
          _error != null ||
          _signature(items) != _signature(_items);
      if (changed) {
        setState(() {
          _items = items;
          _error = null;
          _needsLogin = false;
          _loading = false;
        });
      }
    } on ClosetException catch (e) {
      if (!mounted || version != _loadVersion) return;
      if (silent && !e.unauthorized) return;
      setState(() {
        _needsLogin = e.unauthorized;
        _error = e.message;
        _loading = false;
      });
    } finally {
      if (version == _loadVersion) _fetching = false;
    }
  }

  Future<void> _openForm() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ClothingFormScreen()),
    );
    if (saved == true && mounted) _load();
  }

  Future<void> _openDetail(Clothing item) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ClothingDetailScreen(item: item)),
    );
    if (mounted) _load(); // the item may have been edited or deleted
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Add item'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text('My Closet',
                      style: Theme.of(context).textTheme.headlineSmall),
                ),
                IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'Search my closet',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _search.clear();
                    _load();
                  },
                ),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
          _buildStatusChips(),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildStatusChips() {
    final options = <String, String>{
      '': 'All',
      ...kStatusLabels,
      'swapped': 'Already swapped',
    };
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: [
          for (final e in options.entries)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(e.value),
                selected: _status == e.key,
                onSelected: (_) {
                  setState(() => _status = e.key);
                  _load();
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _message(String text) {
    // ListView keeps pull-to-refresh working for the message states too.
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        children: [
          const SizedBox(height: 120),
          Center(child: Text(text, textAlign: TextAlign.center)),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return _message(
        _needsLogin
            ? 'Please log in from the Account tab to see your closet.'
            : _error!,
      );
    }
    if (_items.isEmpty) {
      final filtered = _query.trim().isNotEmpty || _status.isNotEmpty;
      return _message(filtered
          ? 'No items match your search.'
          : 'Your closet is empty. Tap "Add item" to start.');
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.72,
        ),
        itemCount: _items.length,
        itemBuilder: (context, i) => ClothingCard(
          item: _items[i],
          onTap: () => _openDetail(_items[i]),
        ),
      ),
    );
  }
}
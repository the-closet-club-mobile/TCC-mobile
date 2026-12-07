import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';
import 'package:the_closet_club_mobile/modules/closet/models/clothing.dart';
import 'package:the_closet_club_mobile/modules/closet/screens/clothing_form_screen.dart';
import 'package:the_closet_club_mobile/modules/closet/services/closet_service.dart';

/// Detail of one of my own items: edit, change availability, delete.
class ClothingDetailScreen extends StatefulWidget {
  final Clothing item;

  const ClothingDetailScreen({super.key, required this.item});

  @override
  State<ClothingDetailScreen> createState() => _ClothingDetailScreenState();
}

class _ClothingDetailScreenState extends State<ClothingDetailScreen> {
  late final ClosetService _service;
  late Clothing _item;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _service = ClosetService(context.read<CookieRequest>());
    _item = widget.item;
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ClothingFormScreen(item: _item)),
    );
    if (saved != true || !mounted) return;
    // Pop back to the list, which reloads and shows the fresh data.
    Navigator.pop(context);
  }

  Future<void> _changeStatus() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Change availability',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            for (final e in kStatusLabels.entries)
              ListTile(
                title: Text(e.value),
                trailing: e.key == _item.status ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, e.key),
              ),
          ],
        ),
      ),
    );
    if (picked == null || picked == _item.status || !mounted) return;
    setState(() => _busy = true);
    try {
      final updated =
          await _service.updateItem(_item.id, fields: {'status': picked});
      if (!mounted) return;
      setState(() => _item = updated);
      _snack('Now: ${updated.statusDisplay}.');
    } on ClosetException catch (e) {
      if (mounted) _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this item?'),
        content: Text('"${_item.name}" will be removed from your closet.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await _service.deleteItem(_item.id);
      if (!mounted) return;
      Navigator.pop(context);
    } on ClosetException catch (e) {
      if (mounted) _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    final photo = item.photo;
    return Scaffold(
      appBar: AppBar(
        title: Text(item.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Edit',
            onPressed: _busy ? null : _edit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: _busy || item.isLocked ? null : _delete,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: photo == null
                ? const ColoredBox(
                    color: AppColors.sand,
                    child: Icon(Icons.checkroom, size: 64),
                  )
                : Image.network(
                    photo,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const ColoredBox(
                      color: AppColors.sand,
                      child: Icon(Icons.broken_image_outlined, size: 48),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name,
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    Chip(label: Text('Size ${item.sizeDisplay}')),
                    Chip(label: Text(item.conditionDisplay)),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  item.description.isEmpty
                      ? 'No description.'
                      : item.description,
                ),
                const SizedBox(height: 20),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.swap_horiz),
                    title: Text(item.statusDisplay),
                    subtitle: Text(
                      item.isLocked
                          ? 'Locked: ${item.lockReason.toLowerCase()}'
                          : 'Tap to change availability',
                    ),
                    trailing: item.isLocked
                        ? const Icon(Icons.lock_outline)
                        : const Icon(Icons.chevron_right),
                    onTap: _busy || item.isLocked ? null : _changeStatus,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
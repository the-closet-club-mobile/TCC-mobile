import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';
import 'package:the_closet_club_mobile/modules/feed/feed_style.dart';
import 'package:the_closet_club_mobile/modules/feed/models/outfit_post.dart';
import 'package:the_closet_club_mobile/modules/feed/services/feed_service.dart';

class PostFormScreen extends StatefulWidget {
  const PostFormScreen({super.key});

  @override
  State<PostFormScreen> createState() => _PostFormScreenState();
}

class _PostFormScreenState extends State<PostFormScreen> {
  static const int _maxImageBytes = 5 * 1024 * 1024; // same limit as the web

  late final FeedService _service;
  final TextEditingController _caption = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  Uint8List? _imageBytes;
  String _imageName = 'outfit.jpg';
  final Set<int> _tagged = {};
  List<TaggedClothing>? _closet; // null while loading
  String? _error;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _service = FeedService(context.read<CookieRequest>());
    _loadCloset();
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _loadCloset() async {
    try {
      final items = await _service.fetchMyClothes();
      if (!mounted) return;
      setState(() => _closet = items);
    } on FeedException catch (e) {
      if (!mounted) return;
      setState(() {
        _closet = const [];
        _error = e.message;
      });
    }
  }

  Future<void> _choosePhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.length > _maxImageBytes) {
        setState(() => _error = 'Image must be under 5 MB.');
        return;
      }
      setState(() {
        _imageBytes = bytes;
        // The API validates the file extension, so make sure there is one.
        _imageName = file.name.contains('.') ? file.name : '${file.name}.jpg';
        _error = null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not open the photo.');
    }
  }

  Future<void> _submit() async {
    final bytes = _imageBytes;
    if (bytes == null) {
      setState(() => _error = 'Please choose an outfit photo.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final post = await _service.createPost(
        imageBytes: bytes,
        filename: _imageName,
        caption: _caption.text.trim(),
        clothesIds: _tagged.toList(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(post);
    } on FeedException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.unauthorized
            ? 'Your session has expired. Please log in again.'
            : e.message;
        _submitting = false;
      });
    }
  }

  Widget _photoPicker() {
    final bytes = _imageBytes;
    return GestureDetector(
      onTap: _submitting ? null : _choosePhoto,
      child: AspectRatio(
        aspectRatio: 4 / 5,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: FeedColors.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: FeedColors.line),
          ),
          child: bytes == null
              ? const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_a_photo_outlined,
                        size: 40, color: FeedColors.muted),
                    SizedBox(height: 8),
                    Text('Add outfit photo',
                        style: TextStyle(color: FeedColors.muted)),
                  ],
                )
              : Image.memory(bytes,
                  fit: BoxFit.cover, width: double.infinity),
        ),
      ),
    );
  }

  Widget _closetPicker() {
    final closet = _closet;
    if (closet == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (closet.isEmpty) {
      return const Text(
        "You haven't added any clothes yet. Add an item in the Closet tab "
        'first, then tag it here.',
        style: TextStyle(color: FeedColors.muted),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: FeedColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: FeedColors.line),
      ),
      child: Column(
        children: [
          for (final c in closet)
            CheckboxListTile(
              value: _tagged.contains(c.id),
              activeColor: AppColors.forest,
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: _submitting
                  ? null
                  : (on) => setState(() {
                        if (on == true) {
                          _tagged.add(c.id);
                        } else {
                          _tagged.remove(c.id);
                        }
                      }),
              secondary: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: c.photo == null
                    ? const Icon(Icons.checkroom)
                    : Image.network(c.photo!,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(Icons.checkroom)),
              ),
              title: Text(c.name),
              subtitle: Text('${c.sizeLabel} · ${c.statusLabel}'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Post an outfit')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _photoPicker(),
          const SizedBox(height: 20),
          TextField(
            controller: _caption,
            enabled: !_submitting,
            maxLength: 500,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: 'Caption',
              hintText: 'Tell us about this outfit...',
              alignLabelWithHint: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
          const SizedBox(height: 12),
          Text('Tag items from your closet',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _closetPicker(),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.ink,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Share outfit'),
          ),
        ],
      ),
    );
  }
}
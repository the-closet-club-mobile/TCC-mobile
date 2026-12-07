import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';
import 'package:the_closet_club_mobile/modules/closet/models/clothing.dart';
import 'package:the_closet_club_mobile/modules/closet/services/closet_service.dart';

/// Add a new item, or edit [item] when it is given. Pops `true` after saving.
class ClothingFormScreen extends StatefulWidget {
  final Clothing? item;

  const ClothingFormScreen({super.key, this.item});

  @override
  State<ClothingFormScreen> createState() => _ClothingFormScreenState();
}

class _ClothingFormScreenState extends State<ClothingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final ClosetService _service;
  late final TextEditingController _name;
  late final TextEditingController _description;
  late String _size;
  late String _condition;
  late String _status;
  Uint8List? _photoBytes;
  String? _photoName;
  bool _saving = false;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    _service = ClosetService(context.read<CookieRequest>());
    final item = widget.item;
    _name = TextEditingController(text: item?.name ?? '');
    _description = TextEditingController(text: item?.description ?? '');
    _size = item?.size ?? 'M';
    _condition = item?.condition ?? 'good';
    _status = item?.status ?? 'personal';
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _photoBytes = bytes;
      _photoName = picked.name;
    });
  }

  void _showPhotoSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickPhoto(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.pop(context);
                _pickPhoto(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_isEdit && _photoBytes == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please add a photo.')));
      return;
    }
    setState(() => _saving = true);
    final fields = {
      'name': _name.text.trim(),
      'size': _size,
      'condition': _condition,
      'status': _status,
      'description': _description.text.trim(),
    };
    try {
      if (_isEdit) {
        await _service.updateItem(
          widget.item!.id,
          fields: fields,
          photoBytes: _photoBytes,
          photoName: _photoName,
        );
      } else {
        await _service.createItem(
          fields: fields,
          photoBytes: _photoBytes!,
          photoName: _photoName ?? 'photo.jpg',
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ClosetException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _photoPreview() {
    final existing = widget.item?.photo;
    Widget child;
    if (_photoBytes != null) {
      child = Image.memory(_photoBytes!, fit: BoxFit.cover);
    } else if (existing != null) {
      child = Image.network(existing, fit: BoxFit.cover);
    } else {
      child = const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_a_photo_outlined, size: 36),
            SizedBox(height: 8),
            Text('Add a photo'),
          ],
        ),
      );
    }
    return InkWell(
      onTap: _saving ? null : _showPhotoSheet,
      child: Container(
        height: 220,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.sand,
          borderRadius: BorderRadius.circular(12),
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    // "Already swapped" can't be picked, but an item that has it keeps it.
    final statusLabels = {
      ...kStatusLabels,
      if (item != null && item.status == 'swapped') 'swapped': 'Already swapped',
    };
    final lockStatus = item?.isLocked ?? false;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit item' : 'Add item')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _photoPreview(),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Item name',
                  hintText: 'e.g. Vintage Denim Jacket',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Item name cannot be empty.'
                    : null,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _size,
                      decoration: const InputDecoration(
                        labelText: 'Size',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final e in kSizeLabels.entries)
                          DropdownMenuItem(value: e.key, child: Text(e.value)),
                      ],
                      onChanged: (v) => setState(() => _size = v ?? _size),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _condition,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Condition',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final e in kConditionLabels.entries)
                          DropdownMenuItem(value: e.key, child: Text(e.value)),
                      ],
                      onChanged: (v) =>
                          setState(() => _condition = v ?? _condition),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _status,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Availability',
                  border: const OutlineInputBorder(),
                  helperText: lockStatus
                      ? 'Locked: ${item!.lockReason.toLowerCase()}.'
                      : null,
                ),
                items: [
                  for (final e in statusLabels.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: lockStatus
                    ? null
                    : (v) => setState(() => _status = v ?? _status),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _description,
                maxLines: 5,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Brand, material, fit, flaws...',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: _saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isEdit ? 'Save changes' : 'Add to closet'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

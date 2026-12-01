import 'package:material_ui/material_ui.dart';

enum AttachChoice { photo, camera, document, location }

/// Bottom sheet behind the "+" button. Returns the chosen option, or null.
Future<AttachChoice?> showAttachSheet(BuildContext context) {
  return showModalBottomSheet<AttachChoice>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.image_outlined),
            title: const Text('Photo'),
            onTap: () => Navigator.of(sheetContext).pop(AttachChoice.photo),
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: const Text('Camera'),
            onTap: () => Navigator.of(sheetContext).pop(AttachChoice.camera),
          ),
          ListTile(
            leading: const Icon(Icons.attach_file),
            title: const Text('Document'),
            onTap: () => Navigator.of(sheetContext).pop(AttachChoice.document),
          ),
          ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: const Text('Location'),
            onTap: () => Navigator.of(sheetContext).pop(AttachChoice.location),
          ),
        ],
      ),
    ),
  );
}

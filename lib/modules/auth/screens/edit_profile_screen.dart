import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/api_config.dart';
import 'package:the_closet_club_mobile/modules/auth/screens/delete_account_screen.dart';

typedef JsonMap = Map<String, dynamic>;

class EditProfileScreen extends StatefulWidget {
  final JsonMap initialProfile;
  final VoidCallback? onAccountDeleted;

  const EditProfileScreen({
    super.key,
    required this.initialProfile,
    this.onAccountDeleted,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const Color _bgCream = Color(0xFFF6EEE3);
  static const Color _cardWhite = Color(0xFFFBFAF8);
  static const Color _olivePrimary = Color(0xFF28432E);
  static const Color _inkDark = Color(0xFF1C291F);
  static const Color _mutedText = Color(0xFF686D66);
  static const Color _borderSand = Color(0xFFE0D9CC);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _bioController;
  late final TextEditingController _lokasiController;

  XFile? _pickedImage;
  Uint8List? _pickedImageBytes;

  bool _isSaving = false;
  bool _isSubmittingVerification = false;
  String _verificationStatus = 'not_submitted';

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile;
    _firstNameController = TextEditingController(text: (p['first_name'] ?? '').toString());
    _lastNameController = TextEditingController(text: (p['last_name'] ?? '').toString());
    _emailController = TextEditingController(text: (p['email'] ?? '').toString());
    _bioController = TextEditingController(text: (p['bio'] ?? '').toString());
    _lokasiController = TextEditingController(text: (p['lokasi'] ?? '').toString());

    if (p['is_verified'] == true) {
      _verificationStatus = 'approved';
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchVerificationStatus();
    });
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _bioController.dispose();
    _lokasiController.dispose();
    super.dispose();
  }

  String? _resolveImageUrl(dynamic rawUrl) {
    if (rawUrl == null) return null;
    final url = rawUrl.toString().trim();
    if (url.isEmpty) return null;
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    return '${ApiConfig.baseUrl}$url';
  }

  Future<void> _fetchVerificationStatus() async {
    final request = context.read<CookieRequest>();
    try {
      final res = await request.get('${ApiConfig.baseUrl}/api/accounts/verification/');
      if (!mounted) return;
      if (res is JsonMap) {
        setState(() {
          if (res['is_verified'] == true) {
            _verificationStatus = 'approved';
          } else {
            _verificationStatus = (res['status'] ?? 'not_submitted').toString();
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _pickedImage = file;
      _pickedImageBytes = bytes;
    });
  }

  Future<void> _handleRequestVerification() async {
    final request = context.read<CookieRequest>();
    setState(() => _isSubmittingVerification = true);

    try {
      final res = await request.post(
        '${ApiConfig.baseUrl}/api/accounts/verification/',
        {},
      );
      if (!mounted) return;
      if (res is JsonMap && (res['status'] == 'pending' || res['status'] == true)) {
        setState(() => _verificationStatus = 'pending');
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                (res['message'] ?? 'Verification request submitted!').toString(),
              ),
            ),
          );
      } else {
        final msg = (res is JsonMap && res['message'] != null)
            ? res['message'].toString()
            : 'Please complete your First Name, Last Name, and Email first.';
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Verification failed: $e')));
    } finally {
      if (mounted) {
        setState(() => _isSubmittingVerification = false);
      }
    }
  }

  Future<void> _handleSaveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    final request = context.read<CookieRequest>();
    final isVerified = widget.initialProfile['is_verified'] == true;
    setState(() => _isSaving = true);

    try {
      if (_pickedImage == null || _pickedImageBytes == null) {
        final payload = <String, dynamic>{
          'bio': _bioController.text.trim(),
          'lokasi': _lokasiController.text.trim(),
        };
        if (!isVerified) {
          payload['first_name'] = _firstNameController.text.trim();
          payload['last_name'] = _lastNameController.text.trim();
          payload['email'] = _emailController.text.trim();
        }

        final uri = Uri.parse('${ApiConfig.baseUrl}/api/accounts/profile/');
        final httpReq = http.Request('PATCH', uri);
        httpReq.headers['Content-Type'] = 'application/json';
        if (request.cookies.isNotEmpty) {
          httpReq.headers['Cookie'] = request.cookies.entries
              .map((e) => '${e.key}=${e.value.value}')
              .join('; ');
          final csrf = request.cookies['csrftoken']?.value;
          if (csrf != null) httpReq.headers['X-CSRFToken'] = csrf;
        }
        httpReq.body = jsonEncode(payload);

        final streamed = await http.Client().send(httpReq);
        final res = await http.Response.fromStream(streamed);

        if (!mounted) return;
        if (res.statusCode >= 200 && res.statusCode < 300) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(const SnackBar(content: Text('Profile updated successfully.')));
          Navigator.of(context).pop(true);
        } else {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text('Update failed (${res.statusCode}): ${res.body}')));
        }
      } else {
        final uri = Uri.parse('${ApiConfig.baseUrl}/api/accounts/profile/');
        final multiReq = http.MultipartRequest('PATCH', uri);
        if (request.cookies.isNotEmpty) {
          multiReq.headers['Cookie'] = request.cookies.entries
              .map((e) => '${e.key}=${e.value.value}')
              .join('; ');
          final csrf = request.cookies['csrftoken']?.value;
          if (csrf != null) multiReq.headers['X-CSRFToken'] = csrf;
        }
        if (!isVerified) {
          multiReq.fields['first_name'] = _firstNameController.text.trim();
          multiReq.fields['last_name'] = _lastNameController.text.trim();
          multiReq.fields['email'] = _emailController.text.trim();
        }
        multiReq.fields['bio'] = _bioController.text.trim();
        multiReq.fields['lokasi'] = _lokasiController.text.trim();
        multiReq.files.add(
          http.MultipartFile.fromBytes(
            'foto_profil',
            _pickedImageBytes!,
            filename: _pickedImage!.name,
          ),
        );

        final streamed = await multiReq.send();
        final res = await http.Response.fromStream(streamed);

        if (!mounted) return;
        if (res.statusCode >= 200 && res.statusCode < 300) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(const SnackBar(content: Text('Profile & photo updated!')));
          Navigator.of(context).pop(true);
        } else {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text('Upload failed (${res.statusCode}): ${res.body}')));
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Error saving profile: $e')));
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _buildVerificationCard(bool isVerified) {
    final isPending = _verificationStatus == 'pending';
    final isApproved = isVerified || _verificationStatus == 'approved';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderSand),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isApproved
                    ? Icons.verified
                    : isPending
                        ? Icons.hourglass_top_rounded
                        : Icons.error_outline,
                color: isApproved
                    ? const Color(0xFF1E7E48)
                    : isPending
                        ? const Color(0xFFD97706)
                        : const Color(0xFFDC2626),
                size: 20,
              ),
              const SizedBox(width: 8),
              const Text(
                'Account Verification',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: _inkDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isApproved
                  ? const Color(0xFFD1FAE5)
                  : isPending
                      ? const Color(0xFFFEF3C7)
                      : const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              isApproved
                  ? 'VERIFIED'
                  : isPending
                      ? 'PENDING'
                      : 'NOT VERIFIED',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.6,
                color: isApproved
                    ? const Color(0xFF065F46)
                    : isPending
                        ? const Color(0xFF92400E)
                        : const Color(0xFF991B1B),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            isApproved
                ? 'Your identity has been verified. Personal identification fields are locked for security.'
                : isPending
                    ? 'Your verification request has been submitted.\nOur team is reviewing your information. This may take a little time. We\'ll notify you when it\'s done.'
                    : 'Your account hasn\'t been verified yet.\nVerify your identity to build trust with the Tcc community and strengthen your account reputation.',
            style: const TextStyle(
              fontSize: 13.5,
              color: _mutedText,
              height: 1.4,
            ),
          ),
          if (!isApproved) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: isPending
                  ? OutlinedButton(
                      onPressed: null,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Request Submitted ✓'),
                    )
                  : OutlinedButton(
                      onPressed: _isSubmittingVerification ? null : _handleRequestVerification,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _olivePrimary,
                        side: const BorderSide(color: _olivePrimary),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _isSubmittingVerification ? 'Submitting...' : 'Request Verification',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.initialProfile;
    final username = (p['username'] ?? '').toString();
    final isVerified = p['is_verified'] == true;
    final currentAvatarUrl = _resolveImageUrl(p['foto_profil']);

    return Scaffold(
      backgroundColor: _bgCream,
      appBar: AppBar(
        title: const Text(
          'Edit Profile',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 44,
                          backgroundColor: const Color(0xFFE7DFD3),
                          backgroundImage: _pickedImageBytes != null
                              ? MemoryImage(_pickedImageBytes!)
                              : (currentAvatarUrl != null
                                  ? NetworkImage(currentAvatarUrl) as ImageProvider
                                  : null),
                          child: (_pickedImageBytes == null && currentAvatarUrl == null)
                              ? Text(
                                  username.isNotEmpty ? username[0].toUpperCase() : '?',
                                  style: const TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.bold,
                                    color: _olivePrimary,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '@$username',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _inkDark,
                          ),
                        ),
                        TextButton(
                          onPressed: _pickPhoto,
                          child: const Text(
                            'Change photo',
                            style: TextStyle(
                              color: _olivePrimary,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),
                  _buildVerificationCard(isVerified),
                  const SizedBox(height: 18),

                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _cardWhite,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _borderSand),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Personal Information',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _inkDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Update your account details below.',
                          style: TextStyle(fontSize: 13, color: _mutedText),
                        ),
                        if (isVerified) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Name and email are locked while your account is verified.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF1E7E48),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        const Text('First Name', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _firstNameController,
                          enabled: !isVerified,
                          decoration: InputDecoration(
                            hintText: 'First Name',
                            filled: true,
                            fillColor: isVerified ? const Color(0xFFEDE7DC) : Colors.white,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: _borderSand),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text('Last Name', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _lastNameController,
                          enabled: !isVerified,
                          decoration: InputDecoration(
                            hintText: 'Last Name',
                            filled: true,
                            fillColor: isVerified ? const Color(0xFFEDE7DC) : Colors.white,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: _borderSand),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text('Email', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _emailController,
                          enabled: !isVerified,
                          decoration: InputDecoration(
                            hintText: 'name@example.com',
                            filled: true,
                            fillColor: isVerified ? const Color(0xFFEDE7DC) : Colors.white,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: _borderSand),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Email is required';
                            return null;
                          },
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Email address is used for account verification.',
                          style: TextStyle(fontSize: 11.5, color: _mutedText),
                        ),
                        const SizedBox(height: 14),
                        const Text('Bio', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _bioController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            hintText: 'Tell the community a little about yourself...',
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: _borderSand),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text('Location', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _lokasiController,
                          decoration: InputDecoration(
                            hintText: 'Enter your location',
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: _borderSand),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text('Profile Picture', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            OutlinedButton(
                              onPressed: _pickPhoto,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _inkDark,
                                side: const BorderSide(color: _borderSand),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text('Choose file'),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _pickedImage != null ? _pickedImage!.name : 'No file chosen',
                                style: const TextStyle(fontSize: 13, color: _mutedText),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : _handleSaveChanges,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _olivePrimary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Save Changes',
                                    style: TextStyle(fontWeight: FontWeight.w600),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _cardWhite,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFF3C6C6)),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Delete Account',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFB91C1C),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'This action cannot be undone. Confirmation required.',
                                style: TextStyle(fontSize: 12.5, color: _mutedText),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton(
                          onPressed: () async {
                            final deleted = await Navigator.of(context).push<bool>(
                              MaterialPageRoute(
                                builder: (_) => const DeleteAccountScreen(),
                              ),
                            );
                            if (!context.mounted) return;
                            if (deleted == true) {
                              Navigator.of(context).pop(false);
                              widget.onAccountDeleted?.call();
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFB91C1C),
                            side: const BorderSide(color: Color(0xFFB91C1C)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
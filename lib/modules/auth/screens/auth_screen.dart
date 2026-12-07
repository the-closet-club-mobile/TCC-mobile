import 'dart:convert';
import 'dart:typed_data';
import 'package:the_closet_club_mobile/modules/auth/screens/profile_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/api_config.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';

class AuthScreen extends StatefulWidget {
  final VoidCallback? onLoginSuccess;

  const AuthScreen({super.key, this.onLoginSuccess});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  // Penanda apakah sedang menampilkan form Register (true) atau Login (false)
  bool _isRegisterMode = false;

  // === State untuk Login ===
  final _loginFormKey = GlobalKey<FormState>();
  String _loginUsername = '';
  String _loginPassword = '';
  bool _obscureLoginPassword = true;
  bool _isLoginLoading = false;

  // === State untuk Register ===
  final _registerFormKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();
  String _regUsername = '';
  String _regEmail = '';
  String _regPassword = '';
  Uint8List? _imageBytes;
  String? _imageName;
  bool _obscureRegPassword = true;
  bool _isRegisterLoading = false;

  Future<void> _handleLogin(CookieRequest request) async {
    if (!_loginFormKey.currentState!.validate()) return;

    setState(() => _isLoginLoading = true);

    try {
      final response = await request.login(
        '${ApiConfig.baseUrl}/api/accounts/auth/login/',
        {
          'username': _loginUsername.trim(),
          'password': _loginPassword,
        },
      );

      if (!mounted) return;

      if (request.loggedIn) {
        final uname = response['username'] ?? _loginUsername;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('Welcome back, $uname!')),
          );
        widget.onLoginSuccess?.call();
      } else {
        final message =
            response['message'] ?? 'Invalid username or password.';
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message.toString())));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Error (${e.runtimeType}): $e'),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isLoginLoading = false);
      }
    }
  }

  Future<void> _pickPhoto() async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      setState(() {
        _imageBytes = bytes;
        _imageName = picked.name;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Failed to pick photo: $e')),
        );
    }
  }

  Future<void> _handleRegister() async {
    if (!_registerFormKey.currentState!.validate()) return;

    setState(() => _isRegisterLoading = true);

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/accounts/auth/register/');
      final request = http.MultipartRequest('POST', uri);

      request.fields['username'] = _regUsername.trim();
      request.fields['email'] = _regEmail.trim();
      request.fields['password'] = _regPassword;

      if (_imageBytes != null && _imageName != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'foto_profil',
            _imageBytes!,
            filename: _imageName!,
          ),
        );
      }

      final streamedResponse = await request.send();
      final responseBody = await streamedResponse.stream.bytesToString();
      final data = jsonDecode(responseBody) as Map<String, dynamic>;

      if (!mounted) return;

      if (streamedResponse.statusCode == 201 && data['status'] == true) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Account created! Please sign in.'),
            ),
          );
        // Pindah kembali ke tampilan Sign In dan bersihkan foto yang dipilih
        setState(() {
          _isRegisterMode = false;
          _imageBytes = null;
          _imageName = null;
        });
      } else {
        final message =
            data['message'] ?? 'Registration failed. Please try again.';
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message.toString())));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Cannot connect to server. Make sure Django server is running.',
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isRegisterLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    if (request.loggedIn) {
      return ProfileScreen(
        onLogoutSuccess: () {
          setState(() {});
        },
      );
    }
    final screenWidth = MediaQuery.of(context).size.width;
    final bool isSmallPhone = screenWidth < 360;
    final double horizontalPadding = isSmallPhone ? 16.0 : 24.0;
    final double cardPadding = isSmallPhone ? 16.0 : 20.0;
    final double headlineSize = isSmallPhone ? 28.0 : 34.0;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 20.0,
            ),
            child: _isRegisterMode
                ? _buildRegisterView(
                    isSmallPhone: isSmallPhone,
                    cardPadding: cardPadding,
                    headlineSize: headlineSize,
                  )
                : _buildLoginView(
                    request: request,
                    isSmallPhone: isSmallPhone,
                    cardPadding: cardPadding,
                    headlineSize: headlineSize,
                  ),
          ),
        ),
      ),
    );
  }

  // ==================== TAMPILAN LOGIN ====================
  Widget _buildLoginView({
    required CookieRequest request,
    required bool isSmallPhone,
    required double cardPadding,
    required double headlineSize,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'A CIRCULAR WAY TO DRESS',
          style: GoogleFonts.workSans(
            fontSize: isSmallPhone ? 10 : 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
            color: AppColors.forest,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Wear Again.\nShare More.\nWaste Less.',
          style: GoogleFonts.gloock(
            fontSize: headlineSize,
            height: 1.15,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Give your wardrobe a second story.',
          style: GoogleFonts.workSans(
            fontSize: isSmallPhone ? 13 : 14,
            color: AppColors.ink.withValues(alpha: 0.75),
          ),
        ),
        const SizedBox(height: 22),

        Container(
          width: double.infinity,
          padding: EdgeInsets.all(cardPadding),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: AppColors.sand),
          ),
          child: Form(
            key: _loginFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Welcome back!',
                  style: GoogleFonts.gloock(
                    fontSize: isSmallPhone ? 20 : 22,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sign in to continue your journey.',
                  style: GoogleFonts.workSans(
                    fontSize: 13,
                    color: AppColors.ink.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 20),

                const _FieldLabel(text: 'USERNAME'),
                const SizedBox(height: 6),
                TextFormField(
                  decoration: _inputDecoration(hintText: 'Enter your username'),
                  onChanged: (value) => _loginUsername = value,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Username cannot be empty.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                const _FieldLabel(text: 'PASSWORD'),
                const SizedBox(height: 6),
                TextFormField(
                  obscureText: _obscureLoginPassword,
                  decoration: _inputDecoration(
                    hintText: 'Enter your password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureLoginPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: AppColors.ink.withValues(alpha: 0.6),
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureLoginPassword = !_obscureLoginPassword;
                        });
                      },
                    ),
                  ),
                  onChanged: (value) => _loginPassword = value,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Password cannot be empty.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 22),

                ElevatedButton(
                  onPressed:
                      _isLoginLoading ? null : () => _handleLogin(request),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.forest,
                    foregroundColor: AppColors.cream,
                    padding: const EdgeInsets.symmetric(vertical: 14.0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                  ),
                  child: _isLoginLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.cream,
                          ),
                        )
                      : Text(
                          'Sign In',
                          style: GoogleFonts.workSans(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                ),
                const SizedBox(height: 12),

                Center(
                  child: TextButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Please contact support to reset your password.',
                            ),
                          ),
                        );
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.forest,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 28),
                    ),
                    child: Text(
                      'Forgot password?',
                      style: GoogleFonts.workSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'New to Tcc? ',
                      style: GoogleFonts.workSans(fontSize: 13),
                    ),
                    GestureDetector(
                      onTap: () {
                        setState(() => _isRegisterMode = true);
                      },
                      child: Text(
                        'Create an account',
                        style: GoogleFonts.workSans(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.forest,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        _buildFooter(),
        const SizedBox(height: 16),
      ],
    );
  }

  // ==================== TAMPILAN REGISTER ====================
  Widget _buildRegisterView({
    required bool isSmallPhone,
    required double cardPadding,
    required double headlineSize,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'JOIN A MORE SUSTAINABLE WARDROBE',
          style: GoogleFonts.workSans(
            fontSize: isSmallPhone ? 10 : 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
            color: AppColors.forest,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Create Your\nAccount',
          style: GoogleFonts.gloock(
            fontSize: headlineSize,
            height: 1.15,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 20),

        Container(
          width: double.infinity,
          padding: EdgeInsets.all(cardPadding),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: AppColors.sand),
          ),
          child: Form(
            key: _registerFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  "Let's get started",
                  style: GoogleFonts.gloock(
                    fontSize: isSmallPhone ? 20 : 22,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your next chapter starts here.',
                  style: GoogleFonts.workSans(
                    fontSize: 13,
                    color: AppColors.ink.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 20),

                const _FieldLabel(text: 'USERNAME'),
                const SizedBox(height: 6),
                TextFormField(
                  decoration: _inputDecoration(hintText: 'Choose a username'),
                  onChanged: (value) => _regUsername = value,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Username cannot be empty.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                const _FieldLabel(text: 'EMAIL'),
                const SizedBox(height: 6),
                TextFormField(
                  keyboardType: TextInputType.emailAddress,
                  decoration: _inputDecoration(hintText: 'name@example.com'),
                  onChanged: (value) => _regEmail = value,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Email cannot be empty.';
                    }
                    if (!value.contains('@') || !value.contains('.')) {
                      return 'Please enter a valid email address.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                const _FieldLabel(text: 'PROFILE PHOTO'),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 10.0,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cream.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10.0),
                    border: Border.all(color: AppColors.sand),
                  ),
                  child: Row(
                    children: [
                      if (_imageBytes != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.memory(
                            _imageBytes!,
                            width: 32,
                            height: 32,
                            fit: BoxFit.cover,
                          ),
                        )
                      else
                        Icon(
                          Icons.photo_camera_outlined,
                          size: 20,
                          color: AppColors.ink.withValues(alpha: 0.6),
                        ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _imageName ?? 'Choose a photo',
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.workSans(
                            fontSize: 13,
                            color: _imageName != null
                                ? AppColors.ink
                                : AppColors.ink.withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: _pickPhoto,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.forest,
                          side: const BorderSide(color: AppColors.forest),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Browse'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                const _FieldLabel(text: 'PASSWORD'),
                const SizedBox(height: 6),
                TextFormField(
                  obscureText: _obscureRegPassword,
                  decoration: _inputDecoration(
                    hintText: 'Create a password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureRegPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: AppColors.ink.withValues(alpha: 0.6),
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureRegPassword = !_obscureRegPassword;
                        });
                      },
                    ),
                  ),
                  onChanged: (value) => _regPassword = value,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Password cannot be empty.';
                    }
                    if (value.length < 8) {
                      return 'Password must be at least 8 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: _isRegisterLoading ? null : _handleRegister,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.forest,
                    foregroundColor: AppColors.cream,
                    padding: const EdgeInsets.symmetric(vertical: 14.0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                  ),
                  child: _isRegisterLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.cream,
                          ),
                        )
                      : Text(
                          'Create Account',
                          style: GoogleFonts.workSans(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                ),
                const SizedBox(height: 12),
                Text(
                  'By continuing, you agree to our Terms & Privacy Policy.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.workSans(
                    fontSize: 11,
                    color: AppColors.ink.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Already have an account? ',
                      style: GoogleFonts.workSans(fontSize: 13),
                    ),
                    GestureDetector(
                      onTap: () {
                        setState(() => _isRegisterMode = false);
                      },
                      child: Text(
                        'Sign in',
                        style: GoogleFonts.workSans(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.forest,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        _buildFooter(),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildFooter() {
    return Center(
      child: Column(
        children: [
          Text(
            'Tcc.',
            style: GoogleFonts.gloock(
              fontSize: 22,
              color: AppColors.forest,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Wear Again. Share More. Waste Less.',
            textAlign: TextAlign.center,
            style: GoogleFonts.workSans(
              fontSize: 12,
              color: AppColors.ink.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: GoogleFonts.workSans(
        fontSize: 13,
        color: AppColors.ink.withValues(alpha: 0.45),
      ),
      filled: true,
      fillColor: AppColors.cream.withValues(alpha: 0.5),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10.0),
        borderSide: const BorderSide(color: AppColors.sand),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10.0),
        borderSide: const BorderSide(color: AppColors.sand),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10.0),
        borderSide: const BorderSide(color: AppColors.forest, width: 1.5),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.workSans(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
        color: AppColors.ink,
      ),
    );
  }
}
import 'dart:convert';
import 'package:the_closet_club_mobile/modules/auth/screens/user_closet_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/api_config.dart';

typedef JsonMap = Map<String, dynamic>;

class PublicProfileScreen extends StatefulWidget {
  final String username;
  final void Function(String username)? onViewCloset;

  const PublicProfileScreen({
    super.key,
    required this.username,
    this.onViewCloset,
  });

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  static const Color _bgCream = Color(0xFFF6EEE3);
  static const Color _cardWhite = Color(0xFFFBFAF8);
  static const Color _reviewCardBg = Color(0xFFEDE6D8);
  static const Color _olivePrimary = Color(0xFF28432E);
  static const Color _pillInactive = Color(0xFFDFE4DC);
  static const Color _inkDark = Color(0xFF1C291F);
  static const Color _mutedText = Color(0xFF686D66);
  static const Color _borderSand = Color(0xFFE0D9CC);

  bool _isLoading = true;
  String? _errorMessage;

  JsonMap? _userData;
  List<dynamic> _receivedReviews = [];
  List<dynamic> _givenReviews = [];

  String _selectedReviewTab = 'all'; // 'all', 'received', 'given'
  String _searchQuery = '';
  bool _showAllReviews = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchPublicProfile();
    });
  }

  String? _resolveImageUrl(dynamic rawUrl) {
    if (rawUrl == null) return null;
    final url = rawUrl.toString().trim();
    if (url.isEmpty) return null;
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    return '${ApiConfig.baseUrl}$url';
  }

  Future<void> _fetchPublicProfile() async {
    final request = context.read<CookieRequest>();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profileRes = await request.get(
        '${ApiConfig.baseUrl}/api/accounts/users/${widget.username}/',
      );
      if (profileRes is! JsonMap || profileRes['username'] == null) {
        throw Exception('User profile not found.');
      }

      final reviewsRes = await request.get(
        '${ApiConfig.baseUrl}/api/accounts/users/${widget.username}/reviews/',
      );

      if (!mounted) return;
      setState(() {
        _userData = profileRes;
        if (reviewsRes is List) {
          _receivedReviews = reviewsRes;
        }
        if (profileRes['reviews_given'] is List) {
          _givenReviews = profileRes['reviews_given'] as List<dynamic>;
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not load user profile: $e';
        _isLoading = false;
      });
    }
  }

Future<void> _showEditReviewDialog(JsonMap review) async {
    final reviewId = review['id'];
    if (reviewId == null) return;

    double selectedRating =
        double.tryParse((review['rating'] ?? '5.0').toString()) ?? 5.0;
    final commentController = TextEditingController(
      text: (review['komentar'] ?? '').toString(),
    );
    bool isSubmitting = false;

    final updated = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: _cardWhite,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: const Text(
                'Edit Review',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _inkDark,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Rating',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _inkDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starValue = (index + 1).toDouble();
                      return IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          starValue <= selectedRating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: const Color(0xFFC88A36),
                          size: 32,
                        ),
                        onPressed: isSubmitting
                            ? null
                            : () {
                                setDialogState(() => selectedRating = starValue);
                              },
                      );
                    }),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Comment',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _inkDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: commentController,
                    maxLines: 3,
                    enabled: !isSubmitting,
                    decoration: InputDecoration(
                      hintText: 'Update your review...',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _borderSand),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancel', style: TextStyle(color: _mutedText)),
                ),
                ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          setDialogState(() => isSubmitting = true);
                          final request = context.read<CookieRequest>();
                          final messenger = ScaffoldMessenger.of(this.context);
                          try {
                            final res = await request.postJson(
                              '${ApiConfig.baseUrl}/api/accounts/reviews/$reviewId/edit/',
                              jsonEncode({
                                'rating': selectedRating.toStringAsFixed(1),
                                'komentar': commentController.text.trim(),
                              }),
                            );
                            if (res is Map && res['status'] == true) {
                              messenger
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      (res['message'] ?? 'Review updated.').toString(),
                                    ),
                                  ),
                                );
                              if (dialogContext.mounted) {
                                Navigator.of(dialogContext).pop(true);
                              }
                            } else {
                              final msg = (res is Map && res['message'] != null)
                                  ? res['message'].toString()
                                  : 'Failed to update review.';
                              messenger
                                ..hideCurrentSnackBar()
                                ..showSnackBar(SnackBar(content: Text(msg)));
                              if (dialogContext.mounted) {
                                setDialogState(() => isSubmitting = false);
                              }
                            }
                          } catch (e) {
                            messenger
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(content: Text('Error updating review: $e')),
                              );
                            if (dialogContext.mounted) {
                              setDialogState(() => isSubmitting = false);
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _olivePrimary,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(isSubmitting ? 'Saving...' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );

    commentController.dispose();
    if (updated == true) {
      _fetchPublicProfile();
    }
  }

  List<JsonMap> get _filteredReviews {
    final List<JsonMap> combined = [];

    if (_selectedReviewTab == 'all' || _selectedReviewTab == 'received') {
      for (final item in _receivedReviews) {
        if (item is JsonMap) {
          combined.add({...item, '_type': 'received'});
        }
      }
    }
    if (_selectedReviewTab == 'all' || _selectedReviewTab == 'given') {
      for (final item in _givenReviews) {
        if (item is JsonMap) {
          combined.add({...item, '_type': 'given'});
        }
      }
    }

    if (_searchQuery.trim().isEmpty) return combined;

    final q = _searchQuery.toLowerCase();
    return combined.where((r) {
      final giver = (r['pemberi_username'] ?? '').toString().toLowerCase();
      final receiver = (r['penerima_username'] ?? '').toString().toLowerCase();
      final comment = (r['komentar'] ?? '').toString().toLowerCase();
      return giver.contains(q) || receiver.contains(q) || comment.contains(q);
    }).toList();
  }

  Widget _buildFilterPill(String key, String label) {
    final isSelected = _selectedReviewTab == key;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedReviewTab = key;
          _showAllReviews = false;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? _olivePrimary : _pillInactive,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : _inkDark,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  void _handleViewCloset() {
  if (widget.onViewCloset != null) {
    widget.onViewCloset!(widget.username);
    return;
  }

  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => UserClosetScreen(username: widget.username),
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgCream,
      appBar: AppBar(
        title: Text(
          '@${widget.username}',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _olivePrimary))
          : (_errorMessage != null || _userData == null)
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _errorMessage ?? 'Profile unavailable.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: _inkDark),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _fetchPublicProfile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _olivePrimary,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : _buildProfileBody(),
    );
  }

  Widget _buildProfileBody() {
    final data = _userData!;
    final username = (data['username'] ?? widget.username).toString();
    final firstName = (data['first_name'] ?? '').toString().trim();
    final lastName = (data['last_name'] ?? '').toString().trim();
    final fullName = [firstName, lastName].where((s) => s.isNotEmpty).join(' ');
    final bio = (data['bio'] ?? '').toString().trim();
    final isVerified = data['is_verified'] == true;
    final avgRating = data['average_rating'] ?? 0.0;
    final avatarUrl = _resolveImageUrl(data['foto_profil']);

    String memberYear = '2026';
    if (data['date_joined'] != null && data['date_joined'].toString().length >= 4) {
      memberYear = data['date_joined'].toString().substring(0, 4);
    }

    final totalAllCount = _receivedReviews.length + _givenReviews.length;
    final displayedReviews = _showAllReviews
        ? _filteredReviews
        : _filteredReviews.take(2).toList();

    return RefreshIndicator(
      color: _olivePrimary,
      onRefresh: _fetchPublicProfile,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // Profil Publik + Tombol "View Closet"
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _cardWhite,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: _borderSand.withValues(alpha: 0.6)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: const Color(0xFFE7DFD3),
                        backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                        child: avatarUrl == null
                            ? Text(
                                username.isNotEmpty ? username[0].toUpperCase() : '?',
                                style: const TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                  color: _olivePrimary,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Nama + Tombol View Closet di pojok kanan
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          fullName.isNotEmpty ? fullName : username,
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w600,
                                            color: _inkDark,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (isVerified) ...[
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.verified,
                                          color: Color(0xFF1E7E48),
                                          size: 18,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  onPressed: _handleViewCloset,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _olivePrimary,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                  ),
                                  child: const Text(
                                    'View Closet',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '@$username',
                              style: const TextStyle(
                                fontSize: 14,
                                color: _mutedText,
                              ),
                            ),
                            if (bio.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                bio,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: _inkDark,
                                  height: 1.35,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text(
                              'Member since $memberYear',
                              style: const TextStyle(
                                fontSize: 13,
                                color: _mutedText,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  color: Color(0xFFC88A36),
                                  size: 18,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$avgRating / 5 Star',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: _mutedText,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // Bagian Reviews
                const Text(
                  'Reviews',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    color: _inkDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'What the community says about $username.',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: _mutedText,
                  ),
                ),
                const SizedBox(height: 14),

                TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Search reviews',
                    hintStyle: const TextStyle(
                      fontSize: 14,
                      color: _mutedText,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      size: 20,
                      color: _mutedText,
                    ),
                    filled: true,
                    fillColor: _cardWhite,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: _borderSand),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: _borderSand),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: _olivePrimary),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _buildFilterPill('all', 'All ($totalAllCount)'),
                    _buildFilterPill('received', 'Received'),
                    _buildFilterPill('given', 'Given'),
                  ],
                ),

                const SizedBox(height: 16),

                if (displayedReviews.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _reviewCardBg,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Text(
                      'No reviews yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: _mutedText,
                      ),
                    ),
                  )
                else
                  ...displayedReviews.map((review) {
                    final isGiven = review['_type'] == 'given';
                    final canEdit = review['can_edit'] == true;
                    final peerUsername = isGiven
                        ? (review['penerima_username'] ?? 'User').toString()
                        : (review['pemberi_username'] ?? 'User').toString();
                    final rating = (review['rating'] ?? '').toString();
                    final comment = (review['komentar'] ?? '').toString().trim();
                    final rawDate = (review['tanggal'] ?? '').toString();
                    final shortDate = rawDate.length >= 10
                        ? rawDate.substring(0, 10)
                        : rawDate;

                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: _reviewCardBg,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: const Color(0xFFD8CEBE),
                                child: Text(
                                  peerUsername.isNotEmpty
                                      ? peerUsername[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: _olivePrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isGiven ? 'To @$peerUsername' : '@$peerUsername',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: _inkDark,
                                      ),
                                    ),
                                    if (rating.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Text(
                                            rating,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: _inkDark,
                                            ),
                                          ),
                                          const SizedBox(width: 3),
                                          const Icon(
                                            Icons.star_rounded,
                                            color: Color(0xFFC88A36),
                                            size: 15,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (canEdit)
                                TextButton.icon(
                                  onPressed: () => _showEditReviewDialog(review),
                                  icon: const Icon(Icons.edit_outlined, size: 15),
                                  label: const Text(
                                    'Edit',
                                    style: TextStyle(fontSize: 12.5),
                                  ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: _olivePrimary,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                ),
                            ],
                          ),
                          if (comment.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              '“$comment”',
                              style: const TextStyle(
                                fontSize: 15,
                                color: _inkDark,
                                height: 1.35,
                              ),
                            ),
                          ],
                          if (shortDate.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              'Item exchange · $shortDate',
                              style: const TextStyle(
                                fontSize: 12,
                                color: _mutedText,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),

                if (_filteredReviews.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() => _showAllReviews = !_showAllReviews);
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _cardWhite,
                        foregroundColor: _mutedText,
                        side: const BorderSide(color: _borderSand),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        _showAllReviews ? 'Show less' : 'View all reviews →',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
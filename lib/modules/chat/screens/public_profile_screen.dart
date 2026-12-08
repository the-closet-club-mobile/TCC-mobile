import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/api_config.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';

/// Opens the public profile of [username].
Future<void> openPublicProfile(BuildContext context, String username) {
  return Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => PublicProfileScreen(username: username)),
  );
}

// Parsing helpers. Field names follow the accounts API, with fallbacks.

String _text(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value != null && value is! Map && value.toString().trim().isNotEmpty) {
      return value.toString().trim();
    }
  }
  return '';
}

double? _number(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is num) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value);
      if (parsed != null) return parsed;
    }
  }
  return null;
}

String? _mediaUrl(String raw) {
  if (raw.isEmpty) return null;
  if (raw.startsWith('http')) return raw;
  return '${ApiConfig.baseUrl}${raw.startsWith('/') ? '' : '/'}$raw';
}

class PublicProfile {
  final String username;
  final String fullName;
  final String bio;
  final String location;
  final String? photo;
  final bool isVerified;
  final double? rating;
  final int reviewCount;

  const PublicProfile({
    required this.username,
    required this.fullName,
    required this.bio,
    required this.location,
    required this.photo,
    required this.isVerified,
    required this.rating,
    required this.reviewCount,
  });

  factory PublicProfile.fromJson(Map<String, dynamic> json) {
    final first = _text(json, ['first_name']);
    final last = _text(json, ['last_name']);
    final joined = '$first $last'.trim();
    final verifiedValue = json['is_verified'] ?? json['verified'];
    return PublicProfile(
      username: _text(json, ['username']),
      fullName: joined.isNotEmpty
          ? joined
          : _text(json, ['full_name', 'nama_lengkap', 'nama']),
      bio: _text(json, ['bio', 'deskripsi', 'description']),
      location: _text(json, ['kota', 'lokasi', 'location', 'city']),
      photo: _mediaUrl(
        _text(json, ['foto_profil', 'avatar', 'profile_picture', 'photo']),
      ),
      isVerified:
          verifiedValue == true ||
          _text(json, ['verification_status', 'status_verifikasi']) ==
              'verified',
      rating: _number(json, ['rating', 'average_rating', 'rata_rata_rating']),
      reviewCount:
          _number(json, [
            'review_count',
            'reviews_count',
            'jumlah_review',
            'total_reviews',
          ])?.toInt() ??
          0,
    );
  }
}

class PublicReview {
  final String reviewer;
  final double? rating;
  final String comment;
  final String date;

  const PublicReview({
    required this.reviewer,
    required this.rating,
    required this.comment,
    required this.date,
  });

  factory PublicReview.fromJson(Map<String, dynamic> json) {
    final giver = json['pemberi_review'] ?? json['reviewer'];
    final reviewer = giver is Map<String, dynamic>
        ? _text(giver, ['username'])
        : _text(json, [
            'pemberi_review_username',
            'reviewer_username',
            'pemberi_review',
            'reviewer',
          ]);
    final rawDate = _text(json, ['tanggal', 'created_at', 'date']);
    return PublicReview(
      reviewer: reviewer,
      rating: _number(json, ['rating', 'nilai', 'skor']),
      comment: _text(json, ['komentar', 'comment', 'isi', 'ulasan']),
      date: rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate,
    );
  }
}

class PublicProfileScreen extends StatefulWidget {
  final String username;

  const PublicProfileScreen({super.key, required this.username});

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  late final CookieRequest _request;
  PublicProfile? _profile;
  List<PublicReview> _reviews = [];
  bool _loading = true;
  String? _error;

  String get _base =>
      '${ApiConfig.baseUrl}/api/accounts/users/${Uri.encodeComponent(widget.username)}';

  @override
  void initState() {
    super.initState();
    _request = context.read<CookieRequest>();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _request.get('$_base/');
      if (data is! Map<String, dynamic> || data['username'] == null) {
        throw const FormatException();
      }
      final profile = PublicProfile.fromJson(data);
      final reviews = await _loadReviews();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _reviews = reviews;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load this profile.';
        _loading = false;
      });
    }
  }

  /// Reviews are optional: any failure just hides the section.
  Future<List<PublicReview>> _loadReviews() async {
    try {
      final data = await _request.get('$_base/reviews/');
      final list = data is List
          ? data
          : (data is Map<String, dynamic> && data['results'] is List
                ? data['results'] as List
                : const []);
      return list
          .whereType<Map<String, dynamic>>()
          .map(PublicReview.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('@${widget.username}')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final profile = _profile;
    if (_error != null || profile == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error ?? 'Profile not found.'),
            const SizedBox(height: 8),
            FilledButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildHeader(profile),
          if (profile.bio.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(profile.bio, textAlign: TextAlign.center),
          ],
          const SizedBox(height: 24),
          _buildReviews(),
        ],
      ),
    );
  }

  Widget _buildHeader(PublicProfile profile) {
    final hasRating =
        profile.rating != null &&
        (profile.reviewCount > 0 || _reviews.isNotEmpty);
    final count = profile.reviewCount > 0
        ? profile.reviewCount
        : _reviews.length;
    final initial = profile.username.isEmpty
        ? '?'
        : profile.username[0].toUpperCase();
    return Column(
      children: [
        CircleAvatar(
          radius: 44,
          backgroundColor: AppColors.forest,
          foregroundColor: AppColors.cream,
          backgroundImage: profile.photo == null
              ? null
              : NetworkImage(profile.photo!),
          child: profile.photo == null
              ? Text(initial, style: const TextStyle(fontSize: 32))
              : null,
        ),
        const SizedBox(height: 12),
        if (profile.fullName.isNotEmpty)
          Text(
            profile.fullName,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('@${profile.username}'),
            if (profile.isVerified) ...[
              const SizedBox(width: 4),
              const Icon(Icons.verified, size: 16, color: AppColors.forest),
            ],
          ],
        ),
        if (profile.location.isNotEmpty) ...[
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.place_outlined, size: 14),
              const SizedBox(width: 2),
              Text(profile.location, style: const TextStyle(fontSize: 13)),
            ],
          ),
        ],
        const SizedBox(height: 8),
        Text(
          hasRating
              ? '★ ${profile.rating!.toStringAsFixed(1)} · $count reviews'
              : 'No reviews yet',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildReviews() {
    if (_reviews.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Reviews', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final review in _reviews)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.sand),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        review.reviewer.isEmpty ? 'Anonymous' : review.reviewer,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (review.rating != null)
                      Text('★ ${review.rating!.toStringAsFixed(0)}'),
                  ],
                ),
                if (review.comment.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(review.comment),
                ],
                if (review.date.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(review.date, style: const TextStyle(fontSize: 11)),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

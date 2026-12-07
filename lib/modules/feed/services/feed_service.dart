import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:the_closet_club_mobile/core/api_config.dart';
import 'package:the_closet_club_mobile/modules/feed/models/feed_filters.dart';
import 'package:the_closet_club_mobile/modules/feed/models/outfit_post.dart';

class FeedException implements Exception {
  final String message;
  final bool unauthorized;

  const FeedException(this.message, {this.unauthorized = false});

  @override
  String toString() => message;
}

class FeedService {
  final CookieRequest request;

  FeedService(this.request);

  String _url(String path) => '${ApiConfig.baseUrl}/api/feed$path';

  /// Carries the Django session cookie for uploads and DELETE
  /// (CookieRequest only does this for its own get/post calls).
  Map<String, String> get _authHeaders {
    final headers = <String, String>{};
    request.headers.forEach((key, value) {
      if (key.toLowerCase() == 'cookie') headers['Cookie'] = value;
    });
    return headers;
  }

  bool _isUnauthorized(dynamic data) =>
      data is Map &&
      (data['detail']?.toString().toLowerCase().contains('credentials') ??
          false);

  /// DRF errors are {"detail": "..."} or {"field": ["message"]}.
  String _messageFrom(dynamic data) {
    if (data is Map) {
      if (data['detail'] != null) return data['detail'].toString();
      for (final value in data.values) {
        if (value is List && value.isNotEmpty) return value.first.toString();
        if (value is String) return value;
      }
    }
    return 'Something went wrong. Please try again.';
  }

  dynamic _checkError(dynamic data) {
    if (data is Map && data.containsKey('detail')) {
      throw FeedException(
        data['detail'].toString(),
        unauthorized: _isUnauthorized(data),
      );
    }
    return data;
  }

  Future<PostPage> fetchPosts({
    FeedFilters filters = const FeedFilters(),
    int page = 1,
  }) async {
    final uri = Uri.parse(_url('/posts/')).replace(queryParameters: {
      if (filters.q.isNotEmpty) 'q': filters.q,
      'sort': filters.sort,
      // A list value becomes a repeated key: size=S&size=M
      if (filters.sizes.isNotEmpty) 'size': filters.sizes.toList(),
      if (filters.conditions.isNotEmpty)
        'condition': filters.conditions.toList(),
      if (filters.offers.isNotEmpty) 'offer': filters.offers.toList(),
      'page': '$page',
    });
    dynamic data;
    try {
      data = await request.get(uri.toString());
    } catch (_) {
      throw const FeedException('Could not reach the server.');
    }
    _checkError(data);
    if (data is! Map) {
      throw const FeedException('Unexpected response from the server.');
    }
    return PostPage(
      posts: (data['results'] as List)
          .map((e) => OutfitPost.fromJson(e as Map<String, dynamic>))
          .toList(),
      hasNext: data['has_next'] as bool? ?? false,
      page: data['page'] as int? ?? page,
    );
  }

  Future<OutfitPost> fetchPost(int id) async {
    dynamic data;
    try {
      data = await request.get(_url('/posts/$id/'));
    } catch (_) {
      throw const FeedException('Could not reach the server.');
    }
    _checkError(data);
    return OutfitPost.fromJson(data as Map<String, dynamic>);
  }

  Future<FeedStats> fetchStats() async {
    dynamic data;
    try {
      data = await request.get(_url('/stats/'));
    } catch (_) {
      throw const FeedException('Could not reach the server.');
    }
    _checkError(data);
    return FeedStats.fromJson(data as Map<String, dynamic>);
  }

  /// The logged-in user's closet, used to tag items on a new post.
  Future<List<TaggedClothing>> fetchMyClothes() async {
    dynamic data;
    try {
      data = await request.get(_url('/my-clothes/'));
    } catch (_) {
      throw const FeedException('Could not reach the server.');
    }
    _checkError(data);
    if (data is! List) {
      throw const FeedException('Unexpected response from the server.');
    }
    return data
        .map((e) => TaggedClothing.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Returns the new like state: {liked, like_count}.
  Future<({bool liked, int likeCount})> toggleLike(int id) async {
    dynamic data;
    try {
      data = await request.postJson(_url('/posts/$id/like/'), jsonEncode({}));
    } catch (_) {
      throw const FeedException('Could not reach the server.');
    }
    _checkError(data);
    return (
      liked: data['liked'] as bool,
      likeCount: data['like_count'] as int,
    );
  }

  Future<OutfitPost> createPost({
    required List<int> imageBytes,
    required String filename,
    String caption = '',
    List<int> clothesIds = const [],
  }) async {
    try {
      final req = http.MultipartRequest('POST', Uri.parse(_url('/posts/')))
        ..headers.addAll(_authHeaders)
        ..fields['caption'] = caption
        ..files.add(
          http.MultipartFile.fromBytes('image', imageBytes, filename: filename),
        );
      // `fields` is a Map, so it cannot repeat a key. A file part WITHOUT a
      // filename is sent as a normal form field, which lets "clothes" repeat
      // (what Django's request.POST.getlist('clothes') expects).
      for (final id in clothesIds) {
        req.files.add(http.MultipartFile.fromString('clothes', '$id'));
      }
      final streamed = await req.send();
      final data = jsonDecode(await streamed.stream.bytesToString());
      if (streamed.statusCode == 201) {
        return OutfitPost.fromJson(data as Map<String, dynamic>);
      }
      throw FeedException(
        _messageFrom(data),
        unauthorized: _isUnauthorized(data),
      );
    } on FeedException {
      rethrow;
    } catch (_) {
      throw const FeedException('Upload failed. Check your connection.');
    }
  }

  Future<void> deletePost(int id) async {
    try {
      final response = await http.delete(
        Uri.parse(_url('/posts/$id/')),
        headers: _authHeaders,
      );
      if (response.statusCode == 204) return;
      dynamic data;
      try {
        data = jsonDecode(response.body);
      } catch (_) {}
      throw FeedException(
        _messageFrom(data),
        unauthorized: _isUnauthorized(data),
      );
    } on FeedException {
      rethrow;
    } catch (_) {
      throw const FeedException('Could not reach the server.');
    }
  }
}
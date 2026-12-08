import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:the_closet_club_mobile/core/api_config.dart';
import 'package:the_closet_club_mobile/modules/closet/models/clothing.dart';

class ClosetException implements Exception {
  final String message;
  final bool unauthorized;

  const ClosetException(this.message, {this.unauthorized = false});

  @override
  String toString() => message;
}

class ClosetService {
  final CookieRequest request;

  ClosetService(this.request);

  String _url(String path) => '${ApiConfig.baseUrl}/closet/api$path';

  /// Session cookie for the calls CookieRequest can't make (multipart, DELETE).
  Map<String, String> get _authHeaders {
    final headers = <String, String>{};
    request.headers.forEach((key, value) {
      if (key.toLowerCase() == 'cookie') headers['Cookie'] = value;
    });
    return headers;
  }

  /// DRF errors come back as {"detail": "..."}; turn them into exceptions.
  dynamic _checkError(dynamic data) {
    if (data is Map && data.containsKey('detail')) {
      final detail = data['detail'].toString();
      throw ClosetException(
        detail,
        unauthorized: detail.toLowerCase().contains('credentials'),
      );
    }
    return data;
  }

  /// Message for a non-2xx response: {"detail": ...} or {"field": ["msg"]}.
  String _errorMessage(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      if (body is Map) {
        if (body['detail'] != null) return body['detail'].toString();
        final parts = <String>[];
        body.forEach((field, errors) {
          final text = errors is List ? errors.join(' ') : errors.toString();
          parts.add('$field: $text');
        });
        if (parts.isNotEmpty) return parts.join('\n');
      }
    } catch (_) {}
    return 'Request failed (${res.statusCode}).';
  }

  dynamic _decodeOk(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ClosetException(
        _errorMessage(res),
        unauthorized: res.statusCode == 401 || res.statusCode == 403,
      );
    }
    if (res.body.isEmpty) return null;
    return jsonDecode(res.body);
  }

  Future<List<Clothing>> _fetchList(String url) async {
    dynamic data;
    try {
      data = await request.get(url);
    } catch (_) {
      throw const ClosetException('Could not reach the server.');
    }
    _checkError(data);
    if (data is! List) {
      throw const ClosetException('Unexpected response from the server.');
    }
    return data
        .map((e) => Clothing.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// My own closet. [status] is one of [kStatusLabels] (or 'swapped').
  Future<List<Clothing>> fetchItems({String q = '', String? status}) {
    final params = <String, String>{
      if (q.trim().isNotEmpty) 'q': q.trim(),
      if (status != null && status.isNotEmpty) 'status': status,
    };
    final uri = Uri.parse(_url('/items/')).replace(
      queryParameters: params.isEmpty ? null : params,
    );
    return _fetchList(uri.toString());
  }

  /// Another user's public catalog (items they offer). Works for guests too.
  Future<List<Clothing>> fetchUserItems(String username) =>
      _fetchList(_url('/users/${Uri.encodeComponent(username)}/items/'));

  Future<Clothing> createItem({
    required Map<String, String> fields,
    required List<int> photoBytes,
    required String photoName,
  }) =>
      _sendMultipart('POST', '/items/', fields, photoBytes, photoName);

  /// Only the given [fields] change; [photoBytes] replaces the photo if set.
  Future<Clothing> updateItem(
    int id, {
    required Map<String, String> fields,
    List<int>? photoBytes,
    String? photoName,
  }) =>
      _sendMultipart('PATCH', '/items/$id/', fields, photoBytes, photoName);

  Future<Clothing> _sendMultipart(
    String method,
    String path,
    Map<String, String> fields,
    List<int>? photoBytes,
    String? photoName,
  ) async {
    http.Response res;
    try {
      final req = http.MultipartRequest(method, Uri.parse(_url(path)))
        ..headers.addAll(_authHeaders)
        ..fields.addAll(fields);
      if (photoBytes != null) {
        req.files.add(
          http.MultipartFile.fromBytes(
            'photo',
            photoBytes,
            filename: photoName ?? 'photo.jpg',
          ),
        );
      }
      res = await http.Response.fromStream(await req.send());
    } catch (_) {
      throw const ClosetException('Could not reach the server.');
    }
    return Clothing.fromJson(_decodeOk(res) as Map<String, dynamic>);
  }

  Future<void> deleteItem(int id) async {
    http.Response res;
    try {
      res = await http.delete(Uri.parse(_url('/items/$id/')),
          headers: _authHeaders);
    } catch (_) {
      throw const ClosetException('Could not reach the server.');
    }
    _decodeOk(res);
  }
}

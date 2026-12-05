import 'dart:convert';

import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:the_closet_club_mobile/core/api_config.dart';

import '../models/swap_request.dart';
import '../models/swap_item.dart';

class SwapException implements Exception {
  final String message;
  final bool unauthorized;

  const SwapException(this.message, {this.unauthorized = false});

  @override
  String toString() => message;
}

class SwapService {
  final CookieRequest request;

  SwapService(this.request);

  Future<dynamic> _fetch(String path, {Map<String, dynamic>? body}) async {
    dynamic data;
    final url = '${ApiConfig.baseUrl}/swap/api/$path';
    try {
      data = body == null
          ? await request.get(url)
          : await request.postJson(url, jsonEncode(body));
    } on FormatException {
      throw const SwapException('Unexpected response from the server.');
    } catch (_) {
      throw const SwapException(
        'Could not reach the server. Please try again.',
      );
    }
    if (data is Map && data.containsKey('detail')) {
      final detail = data['detail'].toString();
      final unauthorized = detail.toLowerCase().contains('credentials');
      throw SwapException(
        unauthorized ? 'Please log in to use Swap.' : detail,
        unauthorized: unauthorized,
      );
    }
    return data;
  }

  Future<List<SwapItem>> getAvailableItems() async {
    final data = await _fetch('items/');
    if (data is! List) {
      throw const SwapException('Unexpected response from the server.');
    }
    try {
      return data
          .map((item) => SwapItem.fromJson(item as Map<String, dynamic>))
          .toList();
    } on TypeError {
      throw const SwapException('Unexpected item data from the server.');
    }
  }

  Future<bool> createRequest(int itemId) async {
    final data = await _fetch('requests/', body: {'requested_item': itemId});
    if (data is! Map || data['created'] is! bool || data['request'] is! Map) {
      throw const SwapException('Unexpected response from the server.');
    }
    return data['created'] as bool;
  }

  Future<List<SwapRequest>> getSwapRequests(String type) async {
    if (type != 'incoming' && type != 'outgoing') {
      throw ArgumentError.value(type, 'type', 'Expected incoming or outgoing');
    }
    final data = await _fetch('requests/$type/');
    if (data is! List) {
      throw const SwapException('Unexpected response from the server.');
    }
    try {
      return data
          .map((item) => SwapRequest.fromJson(item as Map<String, dynamic>))
          .toList();
    } on TypeError {
      throw const SwapException('Unexpected swap data from the server.');
    }
  }
}

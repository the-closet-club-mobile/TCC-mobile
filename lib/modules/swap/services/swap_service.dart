import 'dart:convert';

import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:the_closet_club_mobile/core/api_config.dart';

import '../models/swap_request.dart';
import '../models/swap_item.dart';
import '../models/counter_offer_options.dart';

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
    final session = request.jsonData;
    final wasLoggedIn = request.loggedIn;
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
      final sameSession =
          identical(session, request.jsonData) &&
          wasLoggedIn == request.loggedIn;
      if (unauthorized && !sameSession) {
        throw const SwapException('Your session changed. Please refresh Swap.');
      }
      if (unauthorized) {
        request.loggedIn = false;
      }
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

  Future<String> performAction(int requestId, String action) async {
    if (!{
      'accept',
      'decline',
      'cancel',
      'start',
      'complete',
      'keep',
    }.contains(action)) {
      throw ArgumentError.value(action, 'action');
    }
    final data = await _fetch('requests/$requestId/actions/$action/', body: {});
    if (data is! Map || data['request'] is! Map) {
      throw const SwapException('Unexpected response from the server.');
    }
    return data['notice']?.toString() ?? 'Swap updated.';
  }

  Future<void> submitReview(int requestId, int rating, String comment) async {
    final data = await _fetch(
      'requests/$requestId/review/',
      body: {'rating': rating.toString(), 'komentar': comment.trim()},
    );
    if (data is! Map || data['request'] is! Map) {
      throw const SwapException('Unexpected response from the server.');
    }
  }

  Future<
    List<
      ({
        int id,
        SwapItem item,
        bool? available,
        int? activeRequestId,
        String? activeRequestStatus,
      })
    >
  >
  getInterests() async {
    final data = await _fetch('interests/');
    if (data is! List) {
      throw const SwapException('Unexpected response from the server.');
    }
    try {
      return data
          .map(
            (entry) => (
              id: entry['id'] as int,
              item: SwapItem.fromJson(entry['item'] as Map<String, dynamic>),
              available: entry['available'] as bool?,
              activeRequestId: entry['active_request_id'] as int?,
              activeRequestStatus: entry['active_request_status'] as String?,
            ),
          )
          .toList();
    } on TypeError {
      throw const SwapException('Unexpected item data from the server.');
    }
  }

  Future<void> removeInterest(int interestId) async {
    final data = await _fetch('interests/$interestId/remove/', body: {});
    if (data is! Map || data['removed'] != true) {
      throw const SwapException('Could not remove this saved piece.');
    }
  }

  Future<List<SwapItem>> getUserPieces(String username) async {
    dynamic data;
    try {
      data = await request.get(
        '${ApiConfig.baseUrl}/closet/api/users/${Uri.encodeComponent(username)}/items/',
      );
    } catch (_) {
      throw const SwapException(
        'Could not load this closet. Please try again.',
      );
    }
    if (data is! List) {
      throw const SwapException('Could not load this closet.');
    }
    try {
      return data
          .map((item) => SwapItem.fromJson(item as Map<String, dynamic>))
          .toList();
    } on TypeError {
      throw const SwapException('Unexpected item data from the server.');
    }
  }

  Future<CounterOfferOptions> getCounterOfferOptions(int requestId) async {
    final data = await _fetch('requests/$requestId/counter/');
    try {
      return CounterOfferOptions.fromJson(data as Map<String, dynamic>);
    } on TypeError {
      throw const SwapException(
        'Unexpected counter-offer data from the server.',
      );
    }
  }

  Future<void> sendCounterOffer(
    int requestId, {
    required int itemId,
    required String topUpPayer,
    String? topUpAmount,
  }) async {
    final data = await _fetch(
      'requests/$requestId/counter/',
      body: {
        'offered_item': itemId,
        'top_up_payer': topUpPayer,
        if (topUpPayer != 'none') 'top_up_amount': topUpAmount,
      },
    );
    if (data is! Map ||
        data['id'] != requestId ||
        data['status'] != 'countered') {
      throw const SwapException('Unexpected response from the server.');
    }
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

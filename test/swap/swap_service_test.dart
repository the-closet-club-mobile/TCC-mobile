import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:the_closet_club_mobile/modules/swap/services/swap_service.dart';

class _APIRequest extends CookieRequest {
  dynamic response;
  String? postedUrl;
  Map<String, dynamic>? postedBody;
  Completer<dynamic>? pending;

  @override
  Future<dynamic> get(String url) async =>
      pending == null ? response : pending!.future;

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    postedUrl = url;
    postedBody = jsonDecode(data as String) as Map<String, dynamic>;
    return response;
  }
}

void main() {
  test(
    'request JSON includes participant-specific review and confirmation state',
    () async {
      final request = _APIRequest()
        ..response = [
          {
            'id': 7,
            'sender': 1,
            'recipient': 2,
            'status': 'in_progress',
            'offered_item': null,
            'requested_item': 4,
            'requested_item_detail': {
              'id': 4,
              'name': 'Shirt',
              'owner': 'rio',
              'photo': null,
              'size': 'M',
              'condition': 'good',
              'description': 'Cotton',
              'status': 'barter',
            },
            'sender_confirmed_at': '2026-12-09T12:00:00Z',
            'recipient_confirmed_at': null,
            'cancellation_requested_by': 1,
            'has_reviewed': false,
          },
        ];
      final result = (await SwapService(request).getSwapRequests('incoming'))
          .single;
      expect(result.senderConfirmed, isTrue);
      expect(result.recipientConfirmed, isFalse);
      expect(result.cancellationRequestedBy, 1);
      expect(result.hasReviewed, isFalse);
      expect(result.offeredItemDetail, isNull);
      expect(result.requestedItemDetail!.description, 'Cotton');
    },
  );

  test(
    'counter-offer sends only the selected terms in the existing API contract',
    () async {
      final request = _APIRequest()
        ..response = {'id': 7, 'status': 'countered'};
      final service = SwapService(request);
      await service.sendCounterOffer(
        7,
        itemId: 4,
        topUpPayer: 'sender',
        topUpAmount: '50000',
      );
      expect(request.postedUrl, endsWith('/swap/api/requests/7/counter/'));
      expect(request.postedBody, {
        'offered_item': 4,
        'top_up_payer': 'sender',
        'top_up_amount': '50000',
      });
      await service.sendCounterOffer(7, itemId: 4, topUpPayer: 'none');
      expect(request.postedBody, {'offered_item': 4, 'top_up_payer': 'none'});
    },
  );

  test('Interested parses availability and active request metadata', () async {
    final request = _APIRequest()
      ..response = [
        {
          'id': 8,
          'item': {
            'id': 4,
            'name': 'Shirt',
            'owner': 'rio',
            'photo': null,
            'size': 'M',
            'status': 'barter',
          },
          'available': false,
          'active_request_id': 7,
          'active_request_status': 'accepted',
        },
      ];
    final result = (await SwapService(request).getInterests()).single;
    expect(result.available, isFalse);
    expect(result.activeRequestId, 7);
    expect(result.activeRequestStatus, 'accepted');
  });

  test(
    'invalid item payload becomes a Swap error rather than a type crash',
    () async {
      final request = _APIRequest()
        ..response = [
          {'id': 'invalid'},
        ];
      await expectLater(
        SwapService(request).getAvailableItems(),
        throwsA(isA<SwapException>()),
      );
    },
  );

  test('expired session is marked logged out', () async {
    final request = _APIRequest()
      ..loggedIn = true
      ..response = {'detail': 'Authentication credentials were not provided.'};
    await expectLater(
      SwapService(request).getAvailableItems(),
      throwsA(
        isA<SwapException>().having(
          (error) => error.unauthorized,
          'unauthorized',
          true,
        ),
      ),
    );
    expect(request.loggedIn, isFalse);
  });

  test(
    'an old unauthorized response does not invalidate a newer session',
    () async {
      final request = _APIRequest()
        ..loggedIn = true
        ..jsonData = {'username': 'old'}
        ..pending = Completer<dynamic>();
      final result = SwapService(request).getAvailableItems();
      final checked = expectLater(
        result,
        throwsA(
          isA<SwapException>().having(
            (error) => error.unauthorized,
            'must not ask the screen to invalidate a newer session',
            false,
          ),
        ),
      );
      request.jsonData = {'username': 'new'};
      request.pending!.complete({
        'detail': 'Authentication credentials were not provided.',
      });
      await checked;
      expect(request.loggedIn, isTrue);
    },
  );
}

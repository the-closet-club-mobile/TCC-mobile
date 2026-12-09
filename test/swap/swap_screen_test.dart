import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/modules/swap/screens/swap_screen.dart';

class _RequestList extends CookieRequest {
  String firstStatus = 'pending';
  bool firstReviewed = false;
  int incomingLoads = 0;
  bool emptyIncoming = false;
  int? cancellationRequestedBy;
  bool rejectAction = false;
  Completer<dynamic>? pendingIncoming;
  Completer<dynamic>? pendingAction;
  final actions = <String>[];

  _RequestList() {
    loggedIn = true;
    jsonData = {'username': 'maya'};
  }

  @override
  Future<dynamic> get(String url) async {
    if (url.endsWith('/interests/') || url.endsWith('/items/')) return [];
    if (url.endsWith('/requests/outgoing/')) return [];
    incomingLoads++;
    if (pendingIncoming != null) return pendingIncoming!.future;
    if (emptyIncoming) return [];
    return [
      {
        'id': 7,
        'sender': 1,
        'recipient': 2,
        'status': firstStatus,
        'sender_username': 'rio',
        'recipient_username': 'maya',
        'offered_item': null,
        'requested_item': null,
        'has_reviewed': firstReviewed,
        'cancellation_requested_by': cancellationRequestedBy,
      },
      {
        'id': 8,
        'sender': 3,
        'recipient': 2,
        'status': 'completed',
        'sender_username': 'alex',
        'recipient_username': 'maya',
        'offered_item': null,
        'requested_item': null,
        'has_reviewed': true,
      },
    ];
  }

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    actions.add(url);
    if (pendingAction != null) await pendingAction!.future;
    if (rejectAction) return {'detail': 'Please try again.'};
    cancellationRequestedBy = null;
    return {
      'notice': 'Cancellation dismissed. The swap can continue.',
      'request': {'id': 7},
    };
  }
}

Future<void> _open(
  WidgetTester tester,
  _RequestList request, {
  bool requests = true,
  ValueNotifier<int>? pageIndex,
}) async {
  await tester.pumpWidget(
    Provider<CookieRequest>.value(
      value: request,
      child: MaterialApp(
        home: Scaffold(
          body: pageIndex == null
              ? const SwapScreen()
              : ValueListenableBuilder<int>(
                  valueListenable: pageIndex,
                  builder: (_, index, _) => IndexedStack(
                    index: index,
                    children: const [SwapScreen(), Text('Other module')],
                  ),
                ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (requests) {
    await tester.tap(find.text('Swap requests'));
    await tester.pumpAndSettle();
  }
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

void main() {
  testWidgets('an expired response from an old session keeps the new login', (
    tester,
  ) async {
    final request = _RequestList();
    await _open(tester, request);
    request.pendingIncoming = Completer<dynamic>();
    await tester.tap(find.byTooltip('Refresh swap requests'));
    await tester.pump();
    request.jsonData = {'username': 'new_login'};
    request.pendingIncoming!.complete({
      'detail': 'Authentication credentials were not provided.',
    });
    await tester.pumpAndSettle();
    expect(request.loggedIn, isTrue);
    expect(find.text('Find your next swap'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 420.0, 1024.0]) {
    testWidgets('swap tabs fit a $width pixel viewport', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _open(tester, _RequestList());
      for (final label in ['Discover', 'Interested', 'Swap requests']) {
        final bounds = tester.getRect(find.text(label));
        expect(bounds.left, greaterThanOrEqualTo(0));
        expect(bounds.right, lessThanOrEqualTo(width));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Swap starts in Discover and Interested stays inside Swap', (
    tester,
  ) async {
    final request = _RequestList();
    await _open(tester, request, requests: false);
    expect(find.text('No pieces are available for swap yet.'), findsOneWidget);
    expect(request.incomingLoads, 0);
    await tester.tap(find.text('Interested'));
    await tester.pumpAndSettle();
    expect(find.text('No saved pieces yet.'), findsOneWidget);
    expect(find.text('Discover'), findsOneWidget);
    await tester.tap(find.text('Swap requests'));
    await tester.pumpAndSettle();
    expect(find.text('Incoming'), findsOneWidget);
    expect(find.text('From rio'), findsOneWidget);
  });

  testWidgets('request search and status filter can be cleared together', (
    tester,
  ) async {
    await _open(tester, _RequestList());
    await tester.enterText(find.byType(TextField), 'RIO');
    await tester.pumpAndSettle();
    expect(find.text('From rio'), findsOneWidget);
    expect(find.text('From alex'), findsNothing);
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Completed').last);
    await tester.pumpAndSettle();
    expect(find.text('No matching swap requests.'), findsOneWidget);
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('From rio'), findsOneWidget);
    expect(find.text('From alex'), findsOneWidget);
  });

  testWidgets('pending requests update when the other person counters', (
    tester,
  ) async {
    final request = _RequestList();
    await _open(tester, request);
    request.firstStatus = 'countered';
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('Counter offered'), findsOneWidget);
    expect(request.incomingLoads, 2);
  });

  testWidgets('completion by the other participant reveals the review action', (
    tester,
  ) async {
    final request = _RequestList()..firstStatus = 'in_progress';
    await _open(tester, request);
    expect(find.text('Leave review'), findsNothing);
    request.firstStatus = 'completed';
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('Leave review'), findsOneWidget);
  });

  testWidgets('empty Incoming discovers a new request on the next poll', (
    tester,
  ) async {
    final request = _RequestList()..emptyIncoming = true;
    await _open(tester, request);
    expect(find.text('No incoming requests yet'), findsOneWidget);
    request.emptyIncoming = false;
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('From rio'), findsOneWidget);
    expect(request.incomingLoads, 2);
  });

  testWidgets('a slow poll does not overlap and is safe after disposal', (
    tester,
  ) async {
    final request = _RequestList()..emptyIncoming = true;
    await _open(tester, request);
    final pending = Completer<dynamic>();
    request.pendingIncoming = pending;
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 30));
    expect(request.incomingLoads, 2);
    await tester.pumpWidget(const SizedBox.shrink());
    pending.complete([]);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 20));
    expect(request.incomingLoads, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Incoming polling pauses in another main navigation tab', (
    tester,
  ) async {
    final index = ValueNotifier(0);
    addTearDown(index.dispose);
    final request = _RequestList()..emptyIncoming = true;
    await _open(tester, request, pageIndex: index);
    index.value = 1;
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 20));
    expect(request.incomingLoads, 1);
    index.value = 0;
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(request.incomingLoads, 2);
  });

  testWidgets('manual refresh queues once behind a pending poll', (
    tester,
  ) async {
    final request = _RequestList()..emptyIncoming = true;
    await _open(tester, request);
    final pending = Completer<dynamic>();
    request.pendingIncoming = pending;
    await tester.pump(const Duration(seconds: 10));
    await tester.tap(find.byTooltip('Refresh swap requests').first);
    await tester.tap(find.byTooltip('Refresh swap requests').first);
    await tester.pump(const Duration(seconds: 20));
    expect(request.incomingLoads, 2);
    request.pendingIncoming = null;
    request.emptyIncoming = false;
    pending.complete([]);
    await tester.pumpAndSettle();
    expect(request.incomingLoads, 3);
    expect(find.text('From rio'), findsOneWidget);
  });

  testWidgets('Incoming polling pauses while another route is open', (
    tester,
  ) async {
    final request = _RequestList()..emptyIncoming = true;
    await _open(tester, request);
    final navigator = Navigator.of(tester.element(find.byType(SwapScreen)));
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Other page')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 20));
    expect(request.incomingLoads, 1);
    navigator.pop();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(request.incomingLoads, 2);
  });

  testWidgets('Incoming polling pauses in the background', (tester) async {
    final request = _RequestList()..emptyIncoming = true;
    await _open(tester, request);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    await tester.pump(const Duration(seconds: 20));
    expect(request.incomingLoads, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(request.incomingLoads, 2);
  });

  testWidgets('Incoming does not poll while Outgoing is selected', (
    tester,
  ) async {
    final request = _RequestList()..emptyIncoming = true;
    await _open(tester, request);
    await tester.tap(find.text('Outgoing'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 20));
    expect(request.incomingLoads, 1);
    await tester.tap(find.text('Incoming'));
    await tester.pumpAndSettle();
    // TabBarView recreates the Incoming list when returning from Outgoing.
    expect(request.incomingLoads, 2);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(request.incomingLoads, 3);
  });

  testWidgets('only the cancellation requester sees Withdraw cancellation', (
    tester,
  ) async {
    final request = _RequestList()
      ..firstStatus = 'accepted'
      ..cancellationRequestedBy = 1;
    await _open(tester, request);
    expect(find.text('Withdraw cancellation'), findsNothing);
    expect(find.text('Continue swap'), findsOneWidget);
    expect(find.text('Agree to cancel'), findsOneWidget);
  });

  testWidgets('withdrawing uses keep once and reloads the active swap', (
    tester,
  ) async {
    final request = _RequestList()
      ..firstStatus = 'accepted'
      ..cancellationRequestedBy = 2;
    await _open(tester, request);
    await tester.ensureVisible(find.text('Withdraw cancellation'));
    await tester.tap(find.text('Withdraw cancellation'));
    await tester.pumpAndSettle();
    expect(find.text('Withdraw cancellation?'), findsOneWidget);
    request.pendingAction = Completer<dynamic>();
    await tester.tap(find.text('Withdraw cancellation').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Updating...'), findsOneWidget);
    expect(request.actions.single, endsWith('/requests/7/actions/keep/'));
    request.pendingAction!.complete(null);
    await tester.pumpAndSettle();
    expect(find.text('Withdraw cancellation'), findsNothing);
    expect(find.text('Start exchange'), findsOneWidget);
    expect(request.incomingLoads, 2);
  });

  testWidgets('back from withdrawal confirmation does not change the swap', (
    tester,
  ) async {
    final request = _RequestList()
      ..firstStatus = 'in_progress'
      ..cancellationRequestedBy = 2;
    await _open(tester, request);
    await tester.ensureVisible(find.text('Withdraw cancellation'));
    await tester.tap(find.text('Withdraw cancellation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(request.actions, isEmpty);
    expect(find.text('Withdraw cancellation'), findsOneWidget);
  });

  testWidgets('failed withdrawal keeps cancellation available to retry', (
    tester,
  ) async {
    final request = _RequestList()
      ..firstStatus = 'accepted'
      ..cancellationRequestedBy = 2
      ..rejectAction = true;
    await _open(tester, request);
    await tester.ensureVisible(find.text('Withdraw cancellation'));
    await tester.tap(find.text('Withdraw cancellation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Withdraw cancellation').last);
    await tester.pumpAndSettle();
    expect(find.text('Please try again.'), findsOneWidget);
    expect(find.text('Withdraw cancellation'), findsOneWidget);
    expect(request.actions, hasLength(1));
  });
}

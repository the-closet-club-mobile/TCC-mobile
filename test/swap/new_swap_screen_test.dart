import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/modules/swap/screens/new_swap_screen.dart';

class _SwapRequest extends CookieRequest {
  int sentRequests = 0;
  bool rejectRequest = false;

  @override
  Future<dynamic> get(String url) async {
    if (url.endsWith('/interests/')) return [];
    return [
      {
        'id': 1,
        'name': 'Cotton shirt',
        'owner': 'alex',
        'photo': null,
        'size': 'M',
        'status': 'barter',
        'condition': 'good',
      },
      {
        'id': 2,
        'name': 'Denim jacket',
        'owner': 'sam',
        'photo': null,
        'size': 'L',
        'status': 'top_up',
        'condition': 'very_good',
      },
    ];
  }

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    sentRequests++;
    if (rejectRequest) return {'detail': 'This piece is no longer available.'};
    return {
      'created': true,
      'request': {'id': 1},
    };
  }
}

Future<void> _open(WidgetTester tester, _SwapRequest request) async {
  await tester.pumpWidget(
    Provider<CookieRequest>.value(
      value: request,
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const NewSwapScreen()),
              ),
              child: const Text('Open swap'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open swap'));
  await tester.pumpAndSettle();
}

Future<void> _swipeRight(WidgetTester tester) async {
  await tester.drag(find.byType(Dismissible).first, const Offset(700, 0));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('skip, undo and restore do not send a swap request', (
    tester,
  ) async {
    final request = _SwapRequest();
    await _open(tester, request);
    await tester.drag(find.byType(Dismissible).first, const Offset(-700, 0));
    await tester.pumpAndSettle();
    expect(find.text('Cotton shirt'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Cotton shirt'), findsOneWidget);
    await tester.tap(find.byTooltip('Skip piece').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review skipped (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Cotton shirt'), findsOneWidget);
    expect(request.sentRequests, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancelling a right swipe leaves the piece and sends nothing', (
    tester,
  ) async {
    final request = _SwapRequest();
    await _open(tester, request);
    await _swipeRight(tester);
    expect(find.text('Send swap request?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Cotton shirt'), findsOneWidget);
    expect(request.sentRequests, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed right swipe keeps the piece available to retry', (
    tester,
  ) async {
    final request = _SwapRequest()..rejectRequest = true;
    await _open(tester, request);
    await _swipeRight(tester);
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    expect(find.text('This piece is no longer available.'), findsOneWidget);
    expect(find.text('Cotton shirt'), findsOneWidget);
    expect(request.sentRequests, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('confirming a right swipe sends once and returns to requests', (
    tester,
  ) async {
    final request = _SwapRequest();
    await _open(tester, request);
    await _swipeRight(tester);
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    expect(find.text('Open swap'), findsOneWidget);
    expect(request.sentRequests, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search and swap type work together and search can be cleared', (
    tester,
  ) async {
    final request = _SwapRequest();
    await _open(tester, request);
    await tester.enterText(find.byType(TextField), 'SAM');
    await tester.pumpAndSettle();
    expect(find.text('Denim jacket'), findsOneWidget);
    expect(find.text('Cotton shirt'), findsNothing);
    await tester.tap(find.text('Swap only'));
    await tester.pumpAndSettle();
    expect(find.text('No pieces match your search.'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Cotton shirt'), findsOneWidget);
    expect(find.text('Denim jacket'), findsNothing);
  });
}

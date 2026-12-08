import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/modules/swap/screens/swap_screen.dart';

class _RequestList extends CookieRequest {
  String firstStatus = 'pending';
  bool firstReviewed = false;
  int incomingLoads = 0;

  _RequestList() {
    loggedIn = true;
    jsonData = {'username': 'maya'};
  }

  @override
  Future<dynamic> get(String url) async {
    if (url.endsWith('/requests/outgoing/')) return [];
    incomingLoads++;
    return [
      {
        'id': 7, 'sender': 1, 'recipient': 2, 'status': firstStatus,
        'sender_username': 'rio', 'recipient_username': 'maya',
        'offered_item': null, 'requested_item': null,
        'has_reviewed': firstReviewed,
      },
      {
        'id': 8, 'sender': 3, 'recipient': 2, 'status': 'completed',
        'sender_username': 'alex', 'recipient_username': 'maya',
        'offered_item': null, 'requested_item': null, 'has_reviewed': true,
      },
    ];
  }
}

Future<void> _open(WidgetTester tester, _RequestList request) async {
  await tester.pumpWidget(Provider<CookieRequest>.value(
    value: request,
    child: const MaterialApp(home: Scaffold(body: SwapScreen())),
  ));
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

void main() {
  testWidgets('request search and status filter can be cleared together', (tester) async {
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

  testWidgets('pending requests update when the other person counters', (tester) async {
    final request = _RequestList();
    await _open(tester, request);
    request.firstStatus = 'countered';
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('Counter offered'), findsOneWidget);
    expect(request.incomingLoads, 2);
  });

  testWidgets('completion by the other participant reveals the review action', (tester) async {
    final request = _RequestList()..firstStatus = 'in_progress';
    await _open(tester, request);
    expect(find.text('Leave review'), findsNothing);
    request.firstStatus = 'completed';
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('Leave review'), findsOneWidget);
  });
}

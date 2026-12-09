import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/modules/swap/screens/swap_review_screen.dart';

class _ReviewRequest extends CookieRequest {
  final submissions = <Map<String, dynamic>>[];
  bool reject = false;
  Completer<void>? pending;

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    submissions.add(jsonDecode(data as String) as Map<String, dynamic>);
    if (pending != null) await pending!.future;
    if (reject) return {'detail': 'Please try again.'};
    return {
      'request': {'id': 7, 'has_reviewed': true},
    };
  }
}

Future<void> _open(WidgetTester tester, _ReviewRequest request) async {
  await tester.pumpWidget(
    Provider<CookieRequest>.value(
      value: request,
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      const SwapReviewScreen(requestId: 7, username: 'rio'),
                ),
              ),
              child: const Text('Open review'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open review'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('rating remains required when the comment is optional', (
    tester,
  ) async {
    final request = _ReviewRequest();
    await _open(tester, request);
    await tester.tap(find.text('Submit review'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a rating.'), findsOneWidget);
    expect(request.submissions, isEmpty);
  });

  testWidgets('a rating can be submitted without a comment', (tester) async {
    final request = _ReviewRequest();
    await _open(tester, request);
    await tester.tap(find.byTooltip('4 stars'));
    await tester.tap(find.text('Submit review'));
    await tester.pumpAndSettle();
    expect(request.submissions.single, {'rating': '4', 'komentar': ''});
    expect(find.text('Open review'), findsOneWidget);
    expect(find.text('Review swap'), findsNothing);
  });

  testWidgets('a failed review preserves the rating and comment for retry', (
    tester,
  ) async {
    final request = _ReviewRequest()..reject = true;
    await _open(tester, request);
    await tester.tap(find.byTooltip('5 stars'));
    await tester.enterText(find.byType(TextFormField), '  Great swap.  ');
    await tester.tap(find.text('Submit review'));
    await tester.pumpAndSettle();
    expect(find.text('Please try again.'), findsOneWidget);
    expect(find.text('5 / 5'), findsOneWidget);
    request.reject = false;
    await tester.tap(find.text('Submit review'));
    await tester.pumpAndSettle();
    expect(request.submissions.last, {
      'rating': '5',
      'komentar': 'Great swap.',
    });
    expect(find.text('Review swap'), findsNothing);
  });

  testWidgets('saving prevents duplicate submission and survives disposal', (
    tester,
  ) async {
    final request = _ReviewRequest()..pending = Completer<void>();
    await _open(tester, request);
    await tester.tap(find.byTooltip('3 stars'));
    await tester.tap(find.text('Submit review'));
    await tester.pump();
    await tester.tap(find.text('Submitting...'));
    expect(request.submissions, hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
    request.pending!.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

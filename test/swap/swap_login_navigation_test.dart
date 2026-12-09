import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/menu.dart';
import 'package:the_closet_club_mobile/modules/auth/screens/profile_screen.dart';

class _LoginRequest extends CookieRequest {
  int loginCalls = 0;

  @override
  Future<dynamic> login(String url, dynamic data) async {
    loginCalls++;
    loggedIn = true;
    jsonData = {'username': data['username']};
    return jsonData;
  }

  @override
  Future<dynamic> get(String url) async {
    if (url.contains('/api/feed/posts/')) {
      return {'results': [], 'has_next': false};
    }
    if (url.endsWith('/api/feed/stats/')) return <String, dynamic>{};
    if (url.endsWith('/api/accounts/profile/')) {
      return {'username': jsonData['username']};
    }
    return [];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('login through Swap updates the existing Account tab', (
    tester,
  ) async {
    // Font rendering is outside this navigation test; serve local test assets.
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      (message) async {
        final name = const StringCodec().decodeMessage(message);
        if (name == 'AssetManifest.bin') {
          return const StandardMessageCodec().encodeMessage({
            for (final family in ['WorkSans', 'Gloock'])
              for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold'])
                '$family-$weight.ttf': [
                  {'asset': '$family-$weight.ttf'},
                ],
          });
        }
        if (name?.endsWith('.ttf') == true) return ByteData(0);
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        'flutter/assets',
        null,
      );
    });
    final request = _LoginRequest();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
    });
    await tester.pumpWidget(
      Provider<CookieRequest>.value(
        value: request,
        child: const MaterialApp(
          home: HeroMode(enabled: false, child: MyHomePage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back!'), findsOneWidget);
    await tester.tap(find.text('Swap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'maya');
    await tester.enterText(find.byType(TextFormField).at(1), 'test-password');
    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(request.loginCalls, 1);
    expect(request.loggedIn, isTrue);
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('Welcome back!'), findsNothing);
    expect(request.loginCalls, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}

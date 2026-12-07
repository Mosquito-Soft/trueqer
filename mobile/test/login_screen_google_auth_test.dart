import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trueqer/login_screen.dart';
import 'package:trueqer/core/services/auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AuthService().currentUser = null;
    AuthService().authToken = null;
    AuthService().testSignInOverride = () async {
      return const GoogleAccountCredentials(
        id: '109283746501928374',
        email: 'arbitrary.user@gmail.com',
        displayName: 'Arbitrary Google User',
        photoUrl: 'https://lh3.googleusercontent.com/a/avatar',
        idToken: 'invalid_oauth2_google_id_token_xyz',
      );
    };
  });

  tearDown(() {
    AuthService().testSignInOverride = null;
  });

  testWidgets(
      'successfully signs in with an arbitrary Google account using Continue with Google button',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const LoginScreen(),
        routes: {
          '/profile': (context) => const Scaffold(
                body: Text('Profile Screen - Logged In Successfully'),
              ),
        },
      ),
    );
    await tester.pump();

    final googleButton = find.text('Continue with Google');
    expect(googleButton, findsOneWidget);

    await tester.tap(googleButton);
    await tester.pumpAndSettle();

    expect(find.text('Profile Screen - Logged In Successfully'), findsOneWidget);
    expect(AuthService().currentUser, isNotNull);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:babyshophub/screens/auth/login_screen.dart';
import 'package:babyshophub/screens/auth/register_screen.dart';
import 'package:babyshophub/services/auth_service.dart';

AuthService _auth() => AuthService(auth: MockFirebaseAuth(), firestore: FakeFirebaseFirestore());

void main() {
  group('LoginScreen', () {
    testWidgets('shows validation errors for empty/invalid input', (tester) async {
      await tester.pumpWidget(MaterialApp(home: LoginScreen(authService: _auth())));

      final button = find.widgetWithText(ElevatedButton, 'Sign in');
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.text('Email is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(0), 'bad-email');
      await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email.'), findsOneWidget);
    });

    testWidgets('renders login UI with password visibility toggle', (tester) async {
      await tester.pumpWidget(MaterialApp(home: LoginScreen(authService: _auth())));
      expect(find.text('BabyShopHub'), findsOneWidget);
      expect(find.text('Welcome back. Sign in to continue shopping for your little one.'), findsOneWidget);
      expect(find.text('Forgot password?'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    });
  });

  group('RegisterScreen', () {
    testWidgets('shows validation errors', (tester) async {
      await tester.pumpWidget(MaterialApp(home: RegisterScreen(authService: _auth())));

      final button = find.widgetWithText(ElevatedButton, 'Create account');
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Enter your full name.'), findsOneWidget);
      expect(find.text('Email is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
    });

    testWidgets('shows password mismatch', (tester) async {
      await tester.pumpWidget(MaterialApp(home: RegisterScreen(authService: _auth())));
      await tester.enterText(find.byType(TextFormField).at(0), 'Jane Doe');
      await tester.enterText(find.byType(TextFormField).at(1), 'jane@example.com');
      await tester.enterText(find.byType(TextFormField).at(2), 'secret123');
      await tester.enterText(find.byType(TextFormField).at(3), 'secret124');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
      await tester.pumpAndSettle();
      expect(find.text('Passwords do not match.'), findsOneWidget);
    });

    testWidgets('shows password length validation', (tester) async {
      await tester.pumpWidget(MaterialApp(home: RegisterScreen(authService: _auth())));
      await tester.enterText(find.byType(TextFormField).at(0), 'Jane Doe');
      await tester.enterText(find.byType(TextFormField).at(1), 'jane@example.com');
      await tester.enterText(find.byType(TextFormField).at(2), '123');
      await tester.enterText(find.byType(TextFormField).at(3), '123');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
      await tester.pumpAndSettle();
      expect(find.text('Password must be at least 6 characters.'), findsOneWidget);
    });
  });
}

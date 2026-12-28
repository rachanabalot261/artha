import 'package:artha/core/security/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../helpers/app.dart';
import '../helpers/database.dart';

void main() {
  late FakeApp app;
  setUp(() {
    savedSettings();
    app = FakeApp();
  });

  final lockScreen = find.text('Tap to unlock');
  final content = find.byType(NavigationBar);

  Future<void> background(WidgetTester tester, Duration time) async {
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
    app.now = app.now.add(time);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  testWidgets('the app opens after the fingerprint', (tester) async {
    await app.start(tester);
    expect(lockScreen, findsOneWidget);
    expect(content, findsNothing);

    await tester.tap(find.byIcon(Icons.fingerprint));
    await tester.pumpAndSettle();
    expect(app.auth.prompts, 1);
    expect(content, findsOneWidget);
  });

  testWidgets('any other result keeps it closed, and allows another try',
      (tester) async {
    await app.start(tester);
    for (final result in AuthResult.values) {
      if (result == AuthResult.success) continue;
      app.auth.result = result;
      await tester.tap(find.byIcon(Icons.fingerprint));
      await tester.pumpAndSettle();
      expect(content, findsNothing, reason: '$result');
      expect(find.text(app.auth.label(result)), findsOneWidget);
    }
    app.auth.result = AuthResult.success;
    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();
    expect(content, findsOneWidget);
  });

  testWidgets('the first start has nothing to protect', (tester) async {
    app = FakeApp(firstStart: true);
    app.keys.found = false;
    await app.start(tester);
    expect(content, findsOneWidget);
  });

  testWidgets('a phone without a screen lock opens the app and says so',
      (tester) async {
    await app.open(tester, 'Settings');
    expect(find.text('No lock'), findsOneWidget);
    expect(find.text('Lock Now'), findsNothing);
    await background(tester, const Duration(minutes: 5));
    expect(content, findsOneWidget, reason: 'nobody is locked out');
  });

  testWidgets('a database without its password is explained, not replaced',
      (tester) async {
    app.keys.found = false;
    await app.start(tester);
    expect(find.text("Artha can't open its database"), findsOneWidget);
    expect(content, findsNothing);

    app.keys.found = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(lockScreen, findsOneWidget);
  });

  group('auto-lock', () {
    Future<void> unlocked(WidgetTester tester) async {
      await app.start(tester);
      await tester.tap(find.byIcon(Icons.fingerprint));
      await tester.pumpAndSettle();
    }

    testWidgets('after more than 30 seconds in the background', (tester) async {
      await unlocked(tester);
      await background(tester, const Duration(seconds: 30));
      expect(content, findsOneWidget);
      await background(tester, const Duration(seconds: 31));
      expect(lockScreen, findsOneWidget);
      expect(content, findsNothing);
    });

    testWidgets('also closes an open window with data in it', (tester) async {
      await app.db.insert(payment(merchant: 'Swiggy', date: app.now));
      await unlocked(tester);
      await app.goTo(tester, 'Transactions');
      await tester.tap(find.text('Swiggy'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Transaction'), findsOneWidget);

      await background(tester, const Duration(minutes: 1));
      expect(lockScreen, findsOneWidget);
      expect(find.text('Edit Transaction'), findsNothing);
      expect(find.text('Swiggy'), findsNothing);
    });

    testWidgets('can be done by hand', (tester) async {
      await unlocked(tester);
      await app.goTo(tester, 'Settings');
      await tester.tap(find.text('Lock Now'));
      await tester.pumpAndSettle();
      expect(lockScreen, findsOneWidget);
    });
  });
}

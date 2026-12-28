import 'package:artha/services/sms_service.dart';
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

  testWidgets('shows the numbers of the month', (tester) async {
    await app.db.insert(payment(
        amount: 50000,
        category: 'Income',
        type: 'credit',
        date: DateTime(2026, 12, 1)));
    await app.db.insert(payment(amount: 1500, date: DateTime(2026, 12, 2)));
    await app.db.insert(payment(
        amount: 4500, category: 'Shopping', date: DateTime(2026, 12, 3)));
    await app.db.insert(payment(amount: 77, date: DateTime(2026, 11, 3)));
    await app.open(tester, 'Dashboard');

    expect(find.text('Dec 2026'), findsOneWidget);
    expect(find.text('₹50.0K'), findsOneWidget);
    expect(find.text('₹6.0K'), findsOneWidget);
    expect(find.text('₹44.0K'), findsOneWidget);
    expect(find.text('Shopping'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('₹4,500'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    for (final month in ['Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec']) {
      expect(find.text(month), findsOneWidget);
    }
  });

  testWidgets('spending more than the income is no saving', (tester) async {
    await app.db.insert(payment(
        amount: 10000, category: 'Income', type: 'credit', date: app.now));
    await app.db.insert(payment(amount: 15000, date: app.now));
    await app.open(tester, 'Dashboard');
    expect(find.text('−₹5.0K'), findsOneWidget);
  });

  testWidgets('goes to other months, but not into the future', (tester) async {
    await app.db.insert(payment(amount: 77, date: DateTime(2026, 11, 3)));
    await app.open(tester, 'Dashboard');
    expect(find.text('Nothing spent in December 2026'), findsOneWidget);
    expect(find.text('Welcome to Artha'), findsNothing);

    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text('Dec 2026'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('Nov 2026'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
  });

  group('a new phone', () {
    testWidgets('is welcomed and imports when asked to', (tester) async {
      await app.open(tester, 'Dashboard');
      expect(find.text('Welcome to Artha'), findsOneWidget);
      expect(app.sms.askedSince, isNull, reason: 'nothing is read by itself');

      app.sms.inbox = [payment(amount: 450, date: app.now)];
      await tester.tap(find.text('Import from SMS'));
      await tester.pumpAndSettle();

      expect(app.sms.askedSince, DateTime(2025, 12, 15));
      expect(find.text('1 new payment'), findsOneWidget);
      expect(find.text('Welcome to Artha'), findsNothing);
      expect(find.text('Food'), findsOneWidget);
    });

    testWidgets('gets an explanation if Android refuses', (tester) async {
      app.sms.error = const SmsNotAllowedException();
      await app.open(tester, 'Dashboard');
      await tester.tap(find.text('Import from SMS'));
      await tester.pumpAndSettle();
      expect(find.text('Artha may not read SMS'), findsOneWidget);
      expect(find.textContaining('Allow restricted settings'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(
          tester
              .widget<ButtonStyleButton>(find.ancestor(
                  of: find.text('Import from SMS'),
                  matching: find.bySubtype<ElevatedButton>()))
              .enabled,
          isTrue,
          reason: 'can be tried again');
    });
  });
}

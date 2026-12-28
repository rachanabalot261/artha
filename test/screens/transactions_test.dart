import 'package:artha/core/database/database_helper.dart';
import 'package:artha/core/models/transaction_model.dart';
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

  Future<List<TransactionModel>> stored() => app.db.byMonth(2026, 12);

  Future<void> type(WidgetTester tester, String label, String text) =>
      tester.enterText(find.widgetWithText(TextField, label), text);

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  testWidgets('lists the month and finds by name or category', (tester) async {
    await app.db.insert(payment(merchant: 'Swiggy', date: app.now));
    await app.db.insert(payment(
        merchant: 'Asha K',
        amount: 2000,
        category: 'Income',
        type: 'credit',
        date: app.now));
    await app.open(tester, 'Transactions');

    expect(find.text('Transactions, Dec 2026'), findsOneWidget);
    expect(find.text('−₹450'), findsOneWidget);
    expect(find.text('+₹2,000'), findsOneWidget);

    await type(tester, 'Search...', 'food ');
    await tester.pumpAndSettle();
    expect(find.text('Swiggy'), findsOneWidget);
    expect(find.text('Asha K'), findsNothing);

    await type(tester, 'Search...', 'nobody');
    await tester.pumpAndSettle();
    expect(find.text('No transactions'), findsOneWidget);
  });

  testWidgets('a cash payment can be added', (tester) async {
    await app.open(tester, 'Transactions');
    await tap(tester, find.text('Add'));
    await type(tester, 'Merchant / Description', ' Chai ');
    await type(tester, 'Amount (₹)', '1,200.50');
    await tap(tester, find.text('Save'));

    expect(find.text('Add Transaction'), findsNothing);
    expect(find.text('Chai'), findsOneWidget);
    final t = (await stored()).single;
    expect((t.merchant, t.amount, t.type, t.category, t.source, t.date),
        ('Chai', 1200.5, 'debit', 'Other', 'manual', app.now));
  });

  testWidgets('wrong input is explained and not stored', (tester) async {
    await app.open(tester, 'Transactions');
    await tap(tester, find.text('Add'));
    await type(tester, 'Amount (₹)', '-5');
    await tap(tester, find.text('Save'));

    expect(find.text('Who was it?'), findsOneWidget);
    expect(find.text('Like 450 or 1,200.50'), findsOneWidget);
    expect(await stored(), isEmpty);
  });

  testWidgets('a payment that can not be stored is not lost', (tester) async {
    await app.open(tester, 'Transactions');
    await (await app.db.database).close();
    await tap(tester, find.text('Add'));
    await type(tester, 'Merchant / Description', 'Chai');
    await type(tester, 'Amount (₹)', '20');
    await tap(tester, find.text('Save'));

    expect(find.text('That could not be saved. Try again.'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Chai'), findsOneWidget);
  });

  testWidgets('a wrong guess can be corrected', (tester) async {
    await app.db.insertNew(
        [payment(merchant: 'Unknown', category: 'Other', date: app.now)]);
    await app.open(tester, 'Transactions');
    await tap(tester, find.text('Unknown'));
    await type(tester, 'Merchant / Description', 'City Books');
    await tap(tester, find.text('Other').last);
    await tap(tester, find.text('Education').last);
    await tap(tester, find.text('Save'));

    expect(find.text('City Books'), findsOneWidget);
    final t = (await stored()).single;
    expect((t.merchant, t.category, t.amount, t.source),
        ('City Books', 'Education', 450.0, 'sms'));
  });

  group('swiping', () {
    Future<void> swipe(WidgetTester tester, String answer,
        {bool databaseFails = false}) async {
      await app.db.insert(payment(merchant: 'Swiggy', date: app.now));
      await app.open(tester, 'Transactions');
      if (databaseFails) await (await app.db.database).close();
      await tester.drag(find.text('Swiggy'), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(find.text('Remove Swiggy?'), findsOneWidget);
      await tap(tester, find.text(answer));
    }

    testWidgets('deletes after a question', (tester) async {
      await swipe(tester, 'Delete');
      expect(find.text('Swiggy'), findsNothing);
      expect(await stored(), isEmpty);
    });

    testWidgets('shows the payment again if that fails', (tester) async {
      await swipe(tester, 'Delete', databaseFails: true);
      expect(find.text('Swiggy'), findsOneWidget);
      expect(find.text('That could not be deleted'), findsOneWidget);
    });

    testWidgets('does nothing if the user says no', (tester) async {
      await swipe(tester, 'Cancel');
      expect(find.text('Swiggy'), findsOneWidget);
      expect(await stored(), hasLength(1));
    });
  });

  testWidgets('a database that fails is reported, with another try',
      (tester) async {
    var works = false;
    final real = emptyDatabase();
    app = FakeApp(
        db: DatabaseHelper.forTest(
            () async => works ? real.database : throw StateError('broken')));
    await app.open(tester, 'Transactions');
    expect(find.text('The payments could not be read.'), findsOneWidget);

    works = true;
    await tap(tester, find.text('Try again'));
    expect(find.text('No transactions'), findsOneWidget);
  });
}

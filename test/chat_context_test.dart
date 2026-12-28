import 'package:artha/core/database/database_helper.dart';
import 'package:artha/services/prompt_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers/database.dart';

/// The text that leaves the phone, word for word.
void main() {
  final now = DateTime(2026, 12, 15, 18);
  late DatabaseHelper db;
  setUp(() => db = emptyDatabase());

  test('says what was paid and received, and nothing else', () async {
    await db.insertNew([
      payment(
          merchant: 'Swiggy',
          amount: 450,
          date: DateTime(2026, 12, 15, 13),
          rawSms: 'SECRET MESSAGE one',
          account: '9876',
          upiRef: '634000000001'),
      payment(
          merchant: 'Asha K',
          amount: 2000,
          category: 'Income',
          type: 'credit',
          date: DateTime(2026, 12, 9),
          rawSms: 'SECRET MESSAGE two',
          account: '9876',
          upiRef: '634000000002'),
      payment(
          merchant: 'House Rent',
          amount: 9000,
          category: 'Rent',
          date: DateTime(2026, 12, 1),
          rawSms: 'SECRET MESSAGE three',
          account: '9876'),
      payment(
          merchant: 'City Books',
          amount: 700.6,
          category: 'Education',
          date: DateTime(2026, 10, 3),
          rawSms: 'SECRET MESSAGE four',
          account: '9876'),
    ]);

    final text = await buildContext(db, now);

    expect(text, '''
=== USER FINANCIAL DATA ===
Today: 15 Dec 2026

This month so far:
  Income: ₹2000
  Spent: ₹9450
  Left over: ₹-7450

Spent this month by category:
  Rent: ₹9000
  Food: ₹450

Last 7 days (the newest 12 at most):
  15/12 ₹450 paid to Swiggy [Food]
  9/12 ₹2000 received from Asha K [Income]

Last six months:
  Jul 2026: income ₹0, spent ₹0
  Aug 2026: income ₹0, spent ₹0
  Sep 2026: income ₹0, spent ₹0
  Oct 2026: income ₹0, spent ₹701
  Nov 2026: income ₹0, spent ₹0
  Dec 2026: income ₹2000, spent ₹9450
''');
    for (final secret in ['SECRET', '9876', '634000000']) {
      expect(text, isNot(contains(secret)));
    }
  });

  test('names at most twelve payments, the newest', () async {
    await db.insertNew([
      for (var i = 1; i <= 20; i++)
        payment(
            merchant: 'Shop $i',
            rawSms: 'message $i',
            date: DateTime(2026, 12, 14, 0, i)),
    ]);
    final text = await buildContext(db, now);
    final shops = RegExp(r'Shop (\d+) ').allMatches(text).map((m) => m[1]);
    expect(shops, [for (var i = 20; i > 8; i--) '$i']);
  });

  test('leaves out what is older than seven days', () async {
    await db.insertNew([
      payment(
          merchant: 'Old', rawSms: '1', date: DateTime(2026, 12, 8, 23, 59)),
      payment(merchant: 'New', rawSms: '2', date: DateTime(2026, 12, 9)),
    ]);
    final text = await buildContext(db, now);
    expect(text, contains('to New'));
    expect(text, isNot(contains('to Old')));
  });
}

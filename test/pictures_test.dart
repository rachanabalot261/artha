import 'package:artha/app.dart';
import 'package:artha/core/models/transaction_model.dart';
import 'package:artha/services/merchant_category.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers/app.dart';
import 'helpers/database.dart';

/// Makes the pictures of the README from the real screens:
///
///     flutter test --update-goldens test/pictures_test.dart
///
/// Without that option nothing is drawn. The pictures are not compared in
/// other runs, because each system draws letters a little differently.
void main() {
  for (final (tab, file) in [
    ('Dashboard', 'dashboard.png'),
    ('Transactions', 'transactions.png'),
    ('Chat', 'chat_notice.png'),
  ]) {
    testWidgets('docs/$file', skip: !autoUpdateGoldenFiles, (tester) async {
      savedSettings();
      final app = FakeApp()..now = DateTime(2026, 12, 23, 18);
      await app.db.insertNew(_inventedPayments());

      debugDisableShadows = false; // draw them as on a phone
      await app.open(tester, tab);
      await expectLater(
          find.byType(ArthaApp), matchesGoldenFile('../docs/$file'));
      debugDisableShadows = true;
    });
  }
}

/// Half a year of somebody who doesn't exist
List<TransactionModel> _inventedPayments() {
  final list = <TransactionModel>[];
  void add(int month, int day, String name, double amount,
          [String type = 'debit']) =>
      list.add(payment(
        merchant: name,
        amount: amount,
        category: type == 'credit' ? 'Income' : categoryOf(name),
        type: type,
        date: DateTime(2026, month, day, 9 + list.length % 11),
        rawSms: 'message ${list.length}',
      ));

  const spent = {7: 31200.0, 8: 38900.0, 9: 29400.0, 10: 44100.0, 11: 35600.0};
  spent.forEach((month, sum) {
    add(month, 1, 'Acme Software', 52000, 'credit');
    add(month, 2, 'House Rent', 14000);
    add(month, 9, 'Green Grocer', sum - 14000);
  });
  add(12, 1, 'Acme Software', 52000, 'credit');
  add(12, 2, 'House Rent', 14000);
  add(12, 4, 'Old Town Mall', 3299);
  add(12, 5, 'Green Grocer', 1840.5);
  add(12, 8, 'City Electricity Board', 1120);
  add(12, 11, 'Night Owl Cinema', 640);
  add(12, 14, 'Green Grocer', 2210);
  add(12, 16, 'City Pharmacy', 385);
  add(12, 18, 'Asha K', 1500, 'credit');
  add(12, 19, 'City Metro', 500);
  add(12, 20, 'Blue Door Cafe', 460);
  add(12, 21, 'City Bookstore', 899);
  add(12, 22, 'Sunrise Bakery', 145);
  add(12, 23, 'Asha Tea Stall', 40);
  return list;
}

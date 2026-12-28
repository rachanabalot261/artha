import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../helpers/app.dart';
import '../helpers/database.dart';

/// A widget that doesn't fit makes these tests fail by itself.
void main() {
  const phones = {
    'a small phone': (Size(320, 568), 1.0),
    'a small phone with large letters': (Size(360, 640), 1.5),
    'a usual phone': (Size(390, 844), 1.0),
  };

  for (final MapEntry(key: phone, value: (size, textScale)) in phones.entries) {
    testWidgets('everything fits on $phone', (tester) async {
      savedSettings();
      final app = FakeApp()..auth.phoneHasLock = false;
      await app.db.insert(payment(
          merchant: 'A shop with a very long name that does not fit',
          amount: 1234567.89,
          category: 'Entertainment',
          date: app.now));
      await app.db.insert(payment(
          amount: 12345678, type: 'credit', category: 'Income', date: app.now));
      await app.start(tester, size: size, textScale: textScale);

      for (final icon in [
        Icons.receipt_long_outlined,
        Icons.chat_bubble_outline,
        Icons.settings_outlined,
      ]) {
        await tester.tap(find.byIcon(icon).last);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byIcon(Icons.receipt_long_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.text('Add Transaction'), findsOneWidget);
    });
  }
}

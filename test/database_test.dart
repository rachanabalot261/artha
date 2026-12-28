import 'package:artha/core/database/database_helper.dart';
import 'package:artha/core/models/transaction_model.dart';
import 'package:artha/services/sms_parser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'helpers/database.dart';
import 'helpers/messages.dart';

void main() {
  late DatabaseHelper db;
  setUp(() => db = emptyDatabase());

  Future<List<TransactionModel>> stored() =>
      db.byRange(DateTime(2000), DateTime(2100));

  group('a transaction', () {
    test('comes back from the database as it went in', () async {
      final t = payment(
        merchant: "Asha's Café",
        amount: 1200.5,
        rawSms: 'Rs.1,200.50 debited …',
        upiRef: '634000000001',
        date: DateTime(2026, 12, 5, 13, 22, 45, 678),
      );
      await db.insertNew([t]);

      final back = (await stored()).single;
      expect(back.id, isNotNull);
      expect(back.toMap()..['id'] = null, t.toMap());
    });

    test('may lack everything that is optional', () async {
      await db.insert(
          payment(source: 'manual', rawSms: null, account: null, upiRef: null));
      final back = (await stored()).single;
      expect([back.rawSms, back.account, back.upiRef], everyElement(isNull));
    });

    test('can be changed', () async {
      await db.insert(payment(category: 'Other'));
      final t = (await stored()).single;
      await db.update(t.copyWith(category: 'Food', amount: 99));
      final back = (await stored()).single;
      expect((back.id, back.category, back.amount), (t.id, 'Food', 99.0));
      expect(back.merchant, t.merchant);
    });
  });

  group('duplicates', () {
    final noon = DateTime(2026, 12, 5, 12);
    TransactionModel bank(String? ref, {String type = 'debit'}) => payment(
        date: noon, rawSms: 'from the bank $ref', upiRef: ref, type: type);
    TransactionModel app({int minutes = 1, double amount = 450}) => payment(
        date: noon.add(Duration(minutes: minutes)),
        amount: amount,
        rawSms: "You've paid Rs.$amount",
        account: null,
        upiRef: null);

    test('reading the same inbox twice adds nothing', () async {
      final found = [
        for (final p in payments)
          SmsParser.parse(p.body, receivedAt, sender: p.sender)!
      ];
      final first = await db.insertNew(found);
      final before = [for (final t in await stored()) t.toMap()];

      expect(await db.insertNew(found), 0);
      expect([for (final t in await stored()) t.toMap()], before);
      expect(first, before.length);
    });

    test('the same reference in another message is the same payment', () async {
      final a = bank('634000000001');
      final b = payment(
          date: noon.add(const Duration(hours: 3)),
          rawSms: 'other words',
          upiRef: '634000000001');
      expect(await db.insertNew([a, b]), 1);
    });

    test('two equal payments with two references are both kept', () async {
      expect(
          await db.insertNew([bank('634000000001'), bank('634000000002')]), 2);
    });

    test('bank and app write about one payment, in either order', () async {
      for (final order in [
        [bank('634000000001'), app()],
        [app(), bank('634000000001')],
      ]) {
        db = emptyDatabase();
        expect(await db.insertNew(order), 1);
        final t = (await stored()).single;
        expect(t.upiRef, '634000000001', reason: 'learned from the bank');
        expect(t.account, '1234');
      }
    });

    test('the second message fills in an unknown name', () async {
      await db.insertNew([
        payment(
            merchant: 'Unknown',
            category: 'Other',
            date: noon,
            upiRef: '634000000001'),
        app(),
      ]);
      final t = (await stored()).single;
      expect((t.merchant, t.category), ('Swiggy', 'Food'));
    });

    test('ten minutes, a rupee or another account make it another payment',
        () async {
      final others = [
        app(minutes: 10),
        app(amount: 451),
        payment(date: noon, rawSms: 'x', account: '9999', upiRef: null),
      ];
      expect(await db.insertNew([bank('634000000001'), ...others]), 4);
    });

    test('paid and received under one reference is no spending', () async {
      await db.insertNew(
          [bank('634000000001'), bank('634000000001', type: 'credit')]);
      expect((await stored()).single.category, 'Transfer');
      expect(await db.spent(2026, 12), 0);
      expect(await db.income(2026, 12), 0);
    });

    test('a deleted payment does not come back with the next import', () async {
      final found = [bank('634000000001'), app(amount: 99)];
      await db.insertNew(found);
      for (final t in await stored()) {
        await db.delete(t.id!);
      }
      expect(await db.insertNew(found), 0);
      expect(await stored(), isEmpty);
      expect(await db.spent(2026, 12), 0);
      expect(await db.hasPayments(), isFalse);
    });

    test('a corrected payment stays corrected', () async {
      await db.insertNew([app()]);
      final t = (await stored()).single;
      await db.update(t.copyWith(amount: 400, merchant: 'Lunch'));
      expect(await db.insertNew([app()]), 0);
      expect((await stored()).single.merchant, 'Lunch');
    });

    test('what the user typed in is never taken for a duplicate', () async {
      final typed = payment(
          source: 'manual',
          rawSms: null,
          account: null,
          upiRef: null,
          date: noon);
      await db.insert(typed);
      await db.insert(typed);
      expect(await db.insertNew([bank('634000000001')]), 1);
      expect(await stored(), hasLength(3));

      await db.delete((await stored()).last.id!);
      expect(await stored(), hasLength(2));
    });

    test('the table itself refuses a second row with one reference', () async {
      await db.insert(bank('634000000001'));
      expect(
          db.insert(bank('634000000001')), throwsA(isA<DatabaseException>()));
    });
  });

  group('totals', () {
    setUp(() async {
      Future<void> add(double amount, String category, DateTime date,
              [String type = 'debit']) =>
          db.insert(payment(
              amount: amount, category: category, date: date, type: type));

      await add(100, 'Food', DateTime(2026, 12, 1)); // first moment
      await add(250.5, 'Food', DateTime(2026, 12, 31, 23, 59, 59, 999));
      await add(300, 'Transport', DateTime(2026, 12, 10));
      await add(5000, 'Income', DateTime(2026, 12, 10), 'credit');
      await add(999, 'Transfer', DateTime(2026, 12, 10));
      await add(999, 'Transfer', DateTime(2026, 12, 10), 'credit');
      await add(70, 'Food', DateTime(2026, 11, 30, 23, 59, 59));
      await add(80, 'Food', DateTime(2027, 1, 1));
      await add(60, 'Food', DateTime(2026, 7, 1));
      await add(50, 'Food', DateTime(2026, 6, 30));
    });

    test('of a month, without its neighbours and without transfers', () async {
      expect(await db.spent(2026, 12), 650.5);
      expect(await db.income(2026, 12), 5000);
      expect(await db.spent(2026, 8), 0);
      expect(await db.byMonth(2026, 12), hasLength(6),
          reason: 'transfers are listed, only not counted');
    });

    test('by category, the largest first', () async {
      final totals = await db.categoryTotals(2026, 12);
      expect(totals.entries.map((e) => (e.key, e.value)),
          [('Food', 350.5), ('Transport', 300.0)]);
    });

    test('of six months, with zeros where nothing happened', () async {
      final trend = await db.trend6Months(DateTime(2026, 12, 15));
      expect(trend.map((m) => (m.month, m.income, m.spent)), [
        (DateTime(2026, 7), 0.0, 60.0),
        (DateTime(2026, 8), 0.0, 0.0),
        (DateTime(2026, 9), 0.0, 0.0),
        (DateTime(2026, 10), 0.0, 0.0),
        (DateTime(2026, 11), 0.0, 70.0),
        (DateTime(2026, 12), 5000.0, 650.5),
      ]);
    });

    test('of six months across the new year', () async {
      final trend = await db.trend6Months(DateTime(2027, 1, 1));
      expect(trend.first.month, DateTime(2026, 8));
      expect((trend.last.month, trend.last.spent), (DateTime(2027, 1), 80.0));
    });
  });

  test('the list has the newest first', () async {
    for (final day in [3, 9, 6]) {
      await db.insert(payment(date: DateTime(2026, 12, day)));
    }
    expect((await db.byMonth(2026, 12)).map((t) => t.date.day), [9, 6, 3]);
  });

  group('opening', () {
    test('happens once, although a screen asks four things at a time',
        () async {
      var opened = 0;
      final real = emptyDatabase();
      db = DatabaseHelper.forTest(() {
        opened++;
        return real.database;
      });
      await Future.wait([
        db.income(2026, 12),
        db.spent(2026, 12),
        db.categoryTotals(2026, 12),
        db.trend6Months(DateTime(2026, 12)),
      ]);
      expect(opened, 1);
    });

    test('is tried again after it has failed', () async {
      var works = false;
      final real = emptyDatabase();
      db = DatabaseHelper.forTest(
          () async => works ? real.database : throw StateError('no key'));
      await expectLater(db.spent(2026, 12), throwsStateError);
      works = true;
      expect(await db.spent(2026, 12), 0);
    });
  });
}

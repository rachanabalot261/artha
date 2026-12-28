import 'package:artha/core/models/category_model.dart';
import 'package:artha/services/sms_parser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers/messages.dart';

void main() {
  group('is a payment:', () {
    for (final p in payments) {
      test(p.format, () {
        final t = SmsParser.parse(p.body, receivedAt, sender: p.sender);

        expect(t, isNotNull,
            reason: 'ignored: ${SmsParser.whyIgnored(p.body)}');
        expect(t!.type, p.type);
        expect(t.amount, p.amount);
        expect(t.merchant, p.name);
        expect(t.account, p.account);
        expect(t.upiRef, p.ref);
        expect(t.category, p.category);
        expect(t.date, p.time ?? receivedAt);
        expect(t.source, 'sms');
        expect(t.rawSms, p.body);
      });
    }
  });

  group('is ignored:', () {
    for (final n in noPayments) {
      test(n.format, () {
        expect(SmsParser.whyIgnored(n.body, sender: n.sender), n.reason);
        expect(SmsParser.parse(n.body, receivedAt, sender: n.sender), isNull);
      });
    }
  });

  // The parser was written with the messages above at hand. These tests change
  // them, so that it can't be right only for the numbers that it has seen.
  group('changed messages:', () {
    test('another amount', () {
      for (final p in payments) {
        // The first amount is the payment in all but the one with "failed"
        final body = p.body.replaceFirstMapped(
            RegExp(r'((?:Rs\.? ?|INR ?|₹|by )[:.]? ?)([\d,]+(?:\.\d+)?)',
                caseSensitive: false),
            (m) => '${m[1]}7,43,210.55');
        if (p.format.contains('failed')) continue;
        final t = SmsParser.parse(body, receivedAt, sender: p.sender);
        expect(t?.amount, 743210.55, reason: '${p.format}\n$body');
        expect(t?.type, p.type, reason: p.format);
        expect(t?.merchant, p.name, reason: p.format);
      }
    });

    test('another reference number', () {
      for (final p in payments.where((p) => p.ref != null)) {
        final body = p.body.replaceAll(p.ref!, '907158426350');
        final t = SmsParser.parse(body, receivedAt, sender: p.sender);
        expect(t?.upiRef, '907158426350', reason: p.format);
      }
    });

    test('another account', () {
      for (final p in payments.where((p) => p.account?.length == 4)) {
        final body = p.body.replaceAll(p.account!, '8096');
        final t = SmsParser.parse(body, receivedAt, sender: p.sender);
        expect(t?.account, '8096', reason: p.format);
      }
    });

    test('another day', () {
      const day5 = {
        '05-12-26': '28-11-26',
        '05/12/26': '28/11/26',
        '05-12-2026': '28-11-2026',
        '05/12/2026': '28/11/2026',
        '05-Dec-26': '28-Nov-26',
        '05-DEC-26': '28-NOV-26',
        '05-DEC-2026': '28-NOV-2026',
        '05Dec26': '28Nov26',
        '05DEC26': '28NOV26',
        '05DEC2026': '28NOV2026',
        '2026-12-05': '2026-11-28',
        '2026:12:05': '2026:11:28',
      };
      final seen = <String>{};
      for (final p in payments) {
        for (final MapEntry(key: day, value: other) in day5.entries) {
          if (!p.body.contains(day)) continue;
          seen.add(day);
          final t = SmsParser.parse(p.body.replaceAll(day, other), receivedAt,
              sender: p.sender);
          final time = p.time ?? DateTime(2026);
          expect(t?.date, DateTime(2026, 11, 28, time.hour, time.minute),
              reason: '${p.format}, $other');
          break;
        }
      }
      expect(seen, day5.keys.toSet(), reason: 'every format was tried');
    });

    test('capital letters and line breaks do not matter', () {
      for (final p in payments) {
        for (final body in [
          p.body.toUpperCase(),
          p.body.replaceAll(' ', '  '),
          '\r\n${p.body}\r\n',
        ]) {
          final t = SmsParser.parse(body, receivedAt, sender: p.sender);
          expect(t?.amount, p.amount, reason: '${p.format}\n$body');
          expect(t?.type, p.type, reason: '${p.format}\n$body');
          expect(t?.upiRef, p.ref, reason: '${p.format}\n$body');
        }
      }
    });
  });

  group('amount', () {
    double? amountIn(String text) =>
        SmsParser.parse('A/c X1234 debited for $text to SHOP', receivedAt)
            ?.amount;

    test('in all ways to write it', () {
      expect(amountIn('Rs.450'), 450);
      expect(amountIn('Rs 450.5'), 450.5);
      expect(amountIn('Rs:450.00'), 450);
      expect(amountIn('INR 1,299.00'), 1299);
      expect(amountIn('INR1,23,456.78'), 123456.78);
      expect(amountIn('₹12,34,567'), 1234567);
      expect(amountIn('Rs.123456.00'), 123456);
      expect(amountIn('RS. 0.50'), 0.5);
    });

    test('zero, or none in rupees, is no payment', () {
      expect(amountIn('Rs.0.00'), isNull);
      expect(amountIn('USD 20.00'), isNull);
      expect(amountIn('450'), isNull);
    });

    test('is never the balance, even if that comes first', () {
      final t = SmsParser.parse(
          'Avl Bal Rs.99,999.00. A/c X1234 debited by Rs.20.00 at SHOP',
          receivedAt)!;
      expect(t.amount, 20);
    });
  });

  group('date', () {
    DateTime dateIn(String text) => SmsParser.parse(
            'Rs.450 debited from a/c X1234 on $text to SHOP', receivedAt)!
        .date;

    test('a day before arrival has no time', () {
      expect(dateIn('04-12-26'), DateTime(2026, 12, 4));
    });
    test('12-hour clock', () {
      expect(dateIn('05-12-26 12:05:00 AM'), DateTime(2026, 12, 5, 0, 5));
      expect(dateIn('05-12-26 12:05:00 PM'), DateTime(2026, 12, 5, 12, 5));
      expect(dateIn('05-12-26 07:05:00 pm'), DateTime(2026, 12, 5, 19, 5));
    });
    test('that makes no sense is replaced by the time of arrival', () {
      expect(dateIn('45-12-26'), receivedAt);
      expect(dateIn('30-02-26'), receivedAt);
      expect(dateIn('05-12-2034'), receivedAt, reason: 'in the future');
      expect(dateIn('05-12-24'), receivedAt, reason: 'years ago');
    });
  });

  group('name', () {
    String nameIn(String text) =>
        SmsParser.parse('Rs.450 debited from a/c X1234 $text', receivedAt)!
            .merchant;

    test('from a payment address', () {
      expect(nameIn('to VPA city.metro@icici'), 'City Metro');
      expect(nameIn('to indigo.paytm@paytm'), 'Indigo');
      expect(nameIn('to phonepeqr123abc@ybl'), 'PhonePe QR');
      expect(nameIn('to bharatpe.90001@fbpe'), 'BharatPe QR');
      expect(nameIn('to kfc@axis'), 'KFC');
    });
    test('a phone number is shortened to its last digits', () {
      expect(nameIn('to 5550001234@upi'), 'UPI ••1234');
    });
    test('is "Unknown" if there is none', () {
      expect(nameIn(''), 'Unknown');
      expect(nameIn('on 05-12-26'), 'Unknown');
    });
    test('that is very long is cut', () {
      expect(
          nameIn('to ${'VERY LONG NAME ' * 10}').length, lessThanOrEqualTo(40));
    });
  });

  test('nothing in a message can stop the import', () {
    for (final odd in ['', ' ', '\n', '₹', 'Rs.', 'a/c', '😀', 'Rs.1 cr a/c']) {
      expect(() => SmsParser.parse(odd, receivedAt), returnsNormally);
    }
  });

  test('every category of a payment exists in the app', () {
    final known = CategoryModel.all.map((c) => c.name).toSet();
    for (final p in payments) {
      final t = SmsParser.parse(p.body, receivedAt, sender: p.sender)!;
      expect(known, contains(t.category));
    }
  });
}

import 'package:artha/services/sms_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Android side is played by the test: the permission dialog and the
/// channel of MainActivity.kt.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final android =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  const inbox = MethodChannel('artha/sms');
  const sms = 13; // number of the SMS permission in permission_handler
  const denied = 0, granted = 1;

  late int permission;
  late List<String> calls;
  final arrived = DateTime(2026, 12, 5, 13, 23);

  setUp(() {
    permission = granted;
    calls = [];
    android.setMockMethodCallHandler(permissions, (call) async {
      calls.add('${call.method} ${call.arguments}');
      return {sms: permission};
    });
    android.setMockMethodCallHandler(inbox, (call) async {
      calls.add('${call.method} ${call.arguments}');
      return [
        {
          'sender': 'VM-HDFCBK-S',
          'body': 'Sent Rs.450.00\nFrom HDFC Bank A/C *1234\nTo SWIGGY\n'
              'On 05/12/26\nRef 634000000001',
          'date': arrived.millisecondsSinceEpoch,
        },
        {
          'sender': 'VM-HDFCBK-S',
          'body': '482913 is your OTP for Rs.450.00 on your Card 5678',
          'date': arrived.millisecondsSinceEpoch,
        },
      ];
    });
  });

  test('asks, reads, and returns only the payments', () async {
    final since = DateTime(2025, 12, 5);
    final found = await const SmsService().readSmsTransactions(since);

    expect(calls, [
      'requestPermissions [$sms]',
      'readInbox {since: ${since.millisecondsSinceEpoch}}',
    ]);
    final t = found.single;
    expect((t.merchant, t.amount, t.date), ('Swiggy', 450.0, arrived));
  });

  test('reads nothing without the permission', () async {
    permission = denied;
    await expectLater(
        const SmsService().readSmsTransactions(DateTime(2025, 12, 5)),
        throwsA(isA<SmsNotAllowedException>()));
    expect(calls, ['requestPermissions [$sms]']);
  });

  test('an error of the phone is passed on', () async {
    android.setMockMethodCallHandler(
        inbox, (_) async => throw PlatformException(code: 'read_failed'));
    await expectLater(
        const SmsService().readSmsTransactions(DateTime(2025, 12, 5)),
        throwsA(isA<PlatformException>()));
  });
}

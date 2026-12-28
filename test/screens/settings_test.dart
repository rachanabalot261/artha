import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../helpers/app.dart';
import '../helpers/database.dart';

void main() {
  late FakeApp app;
  setUp(() => app = FakeApp());

  Future<void> import(WidgetTester tester) async {
    await tester.tap(find.text('Import from SMS'));
    await tester.pumpAndSettle();
  }

  testWidgets('the import tells what it has found', (tester) async {
    savedSettings();
    await app.open(tester, 'Settings');
    await import(tester);
    expect(find.text('No payments found in your messages'), findsOneWidget);

    app.sms.inbox = [
      payment(date: app.now, rawSms: 'one', upiRef: '634000000001'),
      payment(date: app.now, rawSms: 'two', upiRef: '634000000002'),
    ];
    await import(tester);
    expect(find.text('2 new payments'), findsOneWidget);
    await import(tester);
    expect(find.text('All payments are here already'), findsOneWidget);
    expect(await app.db.byMonth(2026, 12), hasLength(2));

    app.sms.error = PlatformException(code: 'read_failed');
    await import(tester);
    expect(find.text('The messages could not be read'), findsOneWidget);
  });

  testWidgets('says that nothing is sent as long as that is true',
      (tester) async {
    savedSettings();
    await app.open(tester, 'Settings');
    expect(find.text('Nothing leaves this phone.'), findsOneWidget);
    expect(find.text('Turn off'), findsNothing);
  });

  testWidgets('the chat can be turned off again', (tester) async {
    savedSettings(agreed: true, address: '192.168.1.20');
    await app.open(tester, 'Settings');
    expect(find.text('Only the chat sends data, to your own laptop.'),
        findsOneWidget);
    expect(find.textContaining('192.168.1.20'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Turn off'), 100);
    await tester.tap(find.text('Turn off'));
    await tester.pumpAndSettle();

    final saved = await SharedPreferences.getInstance();
    expect(saved.getBool('chat_agreed'), isFalse);
    await app.goTo(tester, 'Chat');
    expect(find.text('Before your first question'), findsOneWidget);
    expect(find.byTooltip('Send'), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '192.168.1.20',
        reason: 'the address is still there for the next time');
  });
}

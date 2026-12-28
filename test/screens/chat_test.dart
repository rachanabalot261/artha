import 'package:artha/services/ai_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../helpers/app.dart';
import '../helpers/database.dart';

void main() {
  late FakeApp app;
  setUp(() => app = FakeApp());

  final notice = find.text('Before your first question');
  final input = find.byType(TextField);

  Future<void> agree(WidgetTester tester, String address) async {
    await tester.enterText(input, address);
    await tester.ensureVisible(find.text('Agree and start'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agree and start'));
    await tester.pumpAndSettle();
  }

  Future<void> ask(WidgetTester tester, String question) async {
    await tester.enterText(input, question);
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
  }

  group('before the user has agreed', () {
    setUp(savedSettings);

    testWidgets('there is a notice and no way to ask', (tester) async {
      await app.open(tester, 'Chat');
      expect(notice, findsOneWidget);
      expect(find.byTooltip('Send'), findsNothing);
      expect(find.textContaining('not encrypted'), findsOneWidget);
      expect(find.byType(ActionChip), findsNothing);
      expect(app.ai.questions, isEmpty);
    });

    testWidgets('the exact text can be read first', (tester) async {
      await app.db.insertNew([payment(merchant: 'Swiggy', date: app.now)]);
      await app.open(tester, 'Chat');
      await tester.ensureVisible(find.text('Show the exact text'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show the exact text'));
      await tester.pumpAndSettle();
      expect(find.textContaining('15/12 ₹450 paid to Swiggy [Food]'),
          findsOneWidget);
      expect(app.ai.contexts, isEmpty, reason: 'shown, not sent');
    });

    testWidgets('an address in the internet is refused', (tester) async {
      await app.open(tester, 'Chat');
      await agree(tester, '8.8.8.8');
      expect(find.text('An address like 192.168.1.20'), findsOneWidget);
      expect(notice, findsOneWidget);
    });

    testWidgets('agreeing opens the chat and is remembered', (tester) async {
      await app.open(tester, 'Chat');
      await agree(tester, ' 192.168.1.20 ');
      expect(notice, findsNothing);
      expect(find.byTooltip('Send'), findsOneWidget);

      final saved = await SharedPreferences.getInstance();
      expect(saved.getBool('chat_agreed'), isTrue);
      expect(saved.getString('chat_address'), '192.168.1.20');
    });
  });

  group('after that', () {
    setUp(() => savedSettings(agreed: true, address: '192.168.1.20'));

    testWidgets('the answer grows word by word', (tester) async {
      await app.db.insertNew([payment(merchant: 'Swiggy', date: app.now)]);
      await app.open(tester, 'Chat');
      await ask(tester, ' Where did I spend the most? ');

      expect(find.text('Where did I spend the most?'), findsOneWidget);
      expect(find.text('…'), findsOneWidget);
      expect(app.ai.questions, ['Where did I spend the most?']);
      expect(app.ai.contexts.single, contains('paid to Swiggy'));

      app.ai.answer.add('On food');
      await tester.pump();
      expect(find.text('On food'), findsOneWidget);
      app.ai.answer.add(', ₹450.');
      await app.ai.answer.close();
      await tester.pumpAndSettle();
      expect(find.text('On food, ₹450.'), findsOneWidget);
    });

    testWidgets('one question at a time', (tester) async {
      await app.open(tester, 'Chat');
      await ask(tester, 'First');
      await ask(tester, 'Second');
      expect(app.ai.questions, ['First']);

      await app.ai.answer.close();
      await tester.pumpAndSettle();
      expect(find.text('Second'), findsOneWidget,
          reason: 'still in the text field');
    });

    testWidgets('an empty question is not sent', (tester) async {
      await app.open(tester, 'Chat');
      await ask(tester, '   ');
      expect(app.ai.questions, isEmpty);
    });

    testWidgets('a suggestion is sent by a tap', (tester) async {
      await app.open(tester, 'Chat');
      await tester.tap(find.text('Where did I spend the most?'));
      await tester.pump();
      expect(app.ai.questions, ['Where did I spend the most?']);
      expect(find.byType(ActionChip), findsNothing);
    });

    testWidgets('a problem is shown and the next question works',
        (tester) async {
      await app.open(tester, 'Chat');
      await ask(tester, 'First');
      app.ai.answer.add('On');
      app.ai.answer.addError(const AiException('The answer broke off.'));
      await tester.pumpAndSettle();
      expect(find.text('On\n\n⚠️ The answer broke off.'), findsOneWidget);

      await ask(tester, 'Second');
      expect(app.ai.questions, ['First', 'Second']);
    });

    testWidgets('a broken database does not leave the chat waiting',
        (tester) async {
      await app.open(tester, 'Chat');
      await (await app.db.database).execute('DROP TABLE transactions');
      await ask(tester, 'First');
      await tester.pumpAndSettle();
      expect(find.text('⚠️ Something went wrong.'), findsOneWidget);
      expect(find.byTooltip('Send'), findsOneWidget);
    });

    testWidgets('the answer goes on while another tab is open', (tester) async {
      await app.open(tester, 'Chat');
      await ask(tester, 'First');
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pump(const Duration(seconds: 1));
      app.ai.answer.add('Done');
      await app.ai.answer.close();
      await tester.pumpAndSettle();
      await app.goTo(tester, 'Chat');
      expect(find.text('Done'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('clearing drops the old answer', (tester) async {
      await app.open(tester, 'Chat');
      await ask(tester, 'First');
      await tester.tap(find.byTooltip('Clear the chat'));
      await tester.pump();
      app.ai.answer.add('Too late');
      await tester.pumpAndSettle();
      expect(find.text('First'), findsNothing);
      expect(find.text('Too late'), findsNothing);
      expect(find.textContaining('Namaste'), findsOneWidget);
    });
  });
}

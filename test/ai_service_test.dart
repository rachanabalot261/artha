import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:artha/core/models/chat_settings.dart';
import 'package:artha/services/ai_services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Real connections to a small server on this computer that plays Ollama.
void main() {
  late HttpServer server;
  late List<Map<String, dynamic>> received; // what arrived at the "laptop"
  late Future<void> Function(HttpResponse) answer;
  var contextWasBuilt = false;

  String line(String word, {bool done = false}) =>
      '${jsonEncode({'model': 'phi3:mini', 'response': word, 'done': done})}\n';

  setUp(() async {
    received = [];
    contextWasBuilt = false;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      try {
        received.add({
          'path': request.uri.path,
          ...jsonDecode(await utf8.decodeStream(request))
              as Map<String, dynamic>,
        });
        await answer(request.response);
      } on HttpException {
        // The app has hung up, as it should after a while
      }
    });
  });
  tearDown(() => server.close(force: true));

  Stream<String> ask({ChatSettings? settings, Duration? patience}) =>
      AiService(patience: patience ?? const Duration(seconds: 5)).ask(
        'Where did I spend the most?',
        settings: settings ??
            ChatSettings(agreed: true, address: '127.0.0.1:${server.port}'),
        context: () async {
          contextWasBuilt = true;
          return 'MY NUMBERS';
        },
      );

  Matcher failsWith(String text) => emitsThrough(emitsError(
      isA<AiException>().having((e) => e.message, 'message', contains(text))));

  group('without consent', () {
    test('nothing is sent and the database is not even read', () async {
      answer = (r) => r.close();
      final settings =
          ChatSettings(agreed: false, address: '127.0.0.1:${server.port}');

      await expectLater(ask(settings: settings), failsWith('not agreed'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(received, isEmpty);
      expect(contextWasBuilt, isFalse);
    });

    test('is how the app starts', () {
      expect(const ChatSettings().agreed, isFalse);
    });

    test('an address outside the home network is as bad as none', () async {
      for (final address in ['', '8.8.8.8', 'example.com']) {
        await expectLater(
            ask(settings: ChatSettings(agreed: true, address: address)),
            failsWith('no address'));
        expect(contextWasBuilt, isFalse);
      }
    });
  });

  test('question, numbers and rules arrive, and the answer comes in words',
      () async {
    answer = (r) async {
      r.write(line('Food') + line(', ₹450.') + line('', done: true));
      await r.close();
    };
    expect(await ask().toList(), ['Food', ', ₹450.']);

    final sent = received.single;
    expect(sent['path'], '/api/generate');
    expect(sent['model'], 'phi3:mini');
    expect(sent['prompt'],
        'MY NUMBERS\nUser Question: Where did I spend the most?');
    expect(sent['system'], contains('Never invent numbers'));
    expect(
        sent.keys, {'path', 'model', 'system', 'prompt', 'stream', 'options'},
        reason: 'nothing else is sent');
  });

  test('no word is lost when the network cuts the text anywhere', () async {
    final bytes =
        utf8.encode(line('Rent ₹9000') + line(' 🏠') + line('', done: true));
    answer = (r) async {
      r.bufferOutput = false;
      for (final byte in bytes) {
        r.add([byte]); // one byte at a time, also in the middle of "₹"
        await r.flush();
      }
      await r.close();
    };
    expect((await ask().toList()).join(), 'Rent ₹9000 🏠');
  });

  group('a problem is explained:', () {
    test('the model is not installed', () async {
      answer = (r) async {
        r.statusCode = 404;
        r.write('{"error":"model \'phi3:mini\' not found"}');
        await r.close();
      };
      await expectLater(ask(), failsWith('ollama pull phi3:mini'));
    });

    test('another error of the server', () async {
      answer = (r) {
        r.statusCode = 500;
        return r.close();
      };
      await expectLater(ask(), failsWith('error 500'));
    });

    test('an error in the middle of the answer', () async {
      answer = (r) async {
        r.write('${line('Foo')}{"error":"out of memory"}\n');
        await r.close();
      };
      await expectLater(
          ask(), emitsInOrder(['Foo', failsWith('out of memory')]));
    });

    test('the answer stops without an end', () async {
      answer = (r) async {
        r.write(line('Foo'));
        await r.close();
      };
      await expectLater(ask(), emitsInOrder(['Foo', failsWith('broke off')]));
    });

    test('the other side is not Ollama', () async {
      answer = (r) async {
        r.write('<html>Welcome to your router</html>');
        await r.close();
      };
      await expectLater(ask(), failsWith('no answer from Ollama'));
    });

    test('a redirect to another address is not followed', () async {
      final other = Uri.parse('http://127.0.0.1:1/other');
      // After a POST, Dart would follow the 303 by itself
      for (final status in [302, 303, 307]) {
        answer = (r) => r.redirect(other, status: status);
        await expectLater(ask(), failsWith('error $status'));
      }
    });

    test('nobody listens there', () async {
      final port = server.port;
      await server.close(force: true);
      await expectLater(
          ask(settings: ChatSettings(agreed: true, address: '127.0.0.1:$port')),
          failsWith('Could not reach 127.0.0.1:$port'));
    });

    test('the laptop is silent', () async {
      final end = Completer<void>();
      answer = (r) => end.future;
      await expectLater(ask(patience: const Duration(milliseconds: 200)),
          failsWith('too long'));
      end.complete();
    });

    test('the laptop falls silent in the middle', () async {
      final end = Completer<void>();
      answer = (r) async {
        r.bufferOutput = false;
        r.write(line('Foo'));
        await r.flush();
        await end.future;
      };
      await expectLater(ask(patience: const Duration(milliseconds: 300)),
          emitsInOrder(['Foo', failsWith('too long')]));
      end.complete();
    });
  });

  group('the address', () {
    String? parsed(String text) => ChatSettings.parseServer(text)?.toString();

    test('may be written in several ways', () {
      const laptop = 'http://192.168.1.20:11434';
      expect(parsed('192.168.1.20'), laptop);
      expect(parsed(' 192.168.1.20 '), laptop);
      expect(parsed('192.168.1.20:11434'), laptop);
      expect(parsed('http://192.168.1.20/'), laptop);
      expect(parsed('192.168.1.20:8080'), 'http://192.168.1.20:8080');
    });

    test('must be in a private network', () {
      for (final home in [
        '10.0.0.5',
        '172.16.0.1',
        '172.31.9.9',
        '127.0.0.1'
      ]) {
        expect(parsed(home), isNotNull, reason: home);
      }
      for (final other in [
        '8.8.8.8', '172.15.0.1', '172.32.0.1', '192.169.1.1', '11.0.0.1', //
        'example.com', 'https://192.168.1.20', 'ftp://10.0.0.5', '', ' ',
        '192.168.1', '192.168.1.300', 'my laptop', '::1',
        '192.168.1.20@example.com', 'http://10.0.0.5.example.com',
      ]) {
        expect(parsed(other), isNull, reason: other);
      }
    });
  });
}

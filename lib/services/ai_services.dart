import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import '../core/models/chat_settings.dart';

/// Something the user can read and act on
class AiException implements Exception {
  final String message;
  const AiException(this.message);
  @override
  String toString() => message;
}

/// Sends a question to the language model on the user's own laptop (Ollama).
class AiService {
  const AiService({this.patience = const Duration(minutes: 2)});

  /// How long to wait for the next word. The first one takes longest, because
  /// Ollama loads the model into memory before it answers.
  final Duration patience;

  static const model = 'phi3:mini';

  static const _system = '''
You are Artha, a private personal finance assistant for an Indian user.
You ONLY know what the transaction data tells you. Never invent numbers.
Rules:
- Use ₹ for amounts. Be specific with actual numbers from the data.
- Keep answers under 120 words unless a detailed breakdown is needed.
- For affordability questions: look at income, current spend, and savings trend.
- If data is insufficient to answer, say so directly.
- Be honest. If spending is high, say so clearly but kindly.
''';

  /// The answer, piece by piece as the model writes it.
  ///
  /// [context] is only called once it is clear that something may be sent, so
  /// without the user's consent the database isn't even read.
  Stream<String> ask(
    String question, {
    required ChatSettings settings,
    required Future<String> Function() context,
  }) async* {
    if (!settings.agreed) {
      throw const AiException('You have not agreed to send anything yet.');
    }
    final server = settings.server;
    if (server == null) {
      throw const AiException('There is no address of a laptop in Settings.');
    }

    final request = http.Request('POST', server.replace(path: '/api/generate'))
      ..followRedirects = false // never to another computer
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode({
        'model': model,
        'system': _system,
        'prompt': '${await context()}\nUser Question: $question',
        'stream': true, // words as they come, not all at once
        'options': {
          'temperature': 0.3, // lower = closer to the data
          'num_predict': 250, // at most this many tokens
        },
      });

    final client =
        IOClient(HttpClient()..connectionTimeout = const Duration(seconds: 5));
    var started = false;
    try {
      final response = await client.send(request).timeout(patience);
      if (response.statusCode != 200) {
        throw AiException(_explain(response.statusCode));
      }
      // One JSON object per line. The network cuts the text anywhere, so the
      // lines have to be put together again before they are decoded.
      final lines = response.stream
          .timeout(patience)
          .transform(utf8.decoder)
          .transform(const LineSplitter());
      await for (final line in lines) {
        if (line.trim().isEmpty) continue;
        final json = jsonDecode(line) as Map<String, dynamic>;
        if (json['error'] != null) {
          throw AiException('Ollama reported an error: ${json['error']}');
        }
        final piece = json['response'] as String? ?? '';
        if (piece.isNotEmpty) {
          started = true;
          yield piece;
        }
        if (json['done'] == true) return;
      }
      throw _brokeOff;
    } on TimeoutException {
      throw const AiException('The laptop is taking too long to answer.');
    } on FormatException {
      throw const AiException('That was no answer from Ollama. '
          'Is the address in Settings right?');
    } on IOException {
      throw started ? _brokeOff : _unreachable(server);
    } on http.ClientException {
      throw started ? _brokeOff : _unreachable(server);
    } finally {
      client.close();
    }
  }

  static const _brokeOff = AiException('The answer broke off.');

  static AiException _unreachable(Uri server) =>
      AiException('Could not reach ${server.authority}.\n\nPlease check:\n'
          '1. Ollama runs on the laptop and accepts other devices\n'
          '2. The phone and the laptop are in the same WiFi\n'
          '3. The address in Settings is the one of the laptop');

  static String _explain(int status) => status == 404
      ? 'The model is not on the laptop yet. Run this there:\n'
          'ollama pull $model'
      : 'Ollama answered with error $status.';
}

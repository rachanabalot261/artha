import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/ai_services.dart';
import '../../services/prompt_builder.dart';
import '../models/chat_settings.dart';
import 'transaction_provider.dart';

final aiServiceProvider = Provider((_) => const AiService());

/// The text that goes to the laptop with a question, also shown in the notice
final chatContextProvider = Provider<Future<String> Function()>((ref) =>
    () => buildContext(ref.read(databaseProvider), ref.read(clockProvider)()));

// ─── CONSENT ────────────────────────────────────────────────────

class ChatSettingsNotifier extends StateNotifier<ChatSettings> {
  ChatSettingsNotifier() : super(const ChatSettings()) {
    _load();
  }

  static const _agreed = 'chat_agreed';
  static const _address = 'chat_address';

  Future<void> _load() async {
    final saved = await SharedPreferences.getInstance();
    if (!mounted) return;
    state = ChatSettings(
      agreed: saved.getBool(_agreed) ?? false,
      address: saved.getString(_address) ?? '',
    );
  }

  Future<void> agree(String address) => _save(true, address.trim());

  /// Nothing is sent any more until the user agrees again.
  Future<void> withdraw() => _save(false, state.address);

  Future<void> _save(bool agreed, String address) async {
    state = ChatSettings(agreed: agreed, address: address);
    final saved = await SharedPreferences.getInstance();
    await saved.setBool(_agreed, agreed);
    await saved.setString(_address, address);
  }
}

final chatSettingsProvider =
    StateNotifierProvider<ChatSettingsNotifier, ChatSettings>(
        (_) => ChatSettingsNotifier());

// ─── CONVERSATION ───────────────────────────────────────────────

class ChatMessage {
  final String text;
  final bool isUser; // true = bubble on the right, false = Artha's bubble
  const ChatMessage({required this.text, required this.isUser});
}

class ChatNotifier extends StateNotifier<List<ChatMessage>> {
  ChatNotifier(this._ref) : super(const [_welcome]);

  final Ref _ref;
  int _conversation = 0; // goes up when the chat is cleared

  static const _welcome = ChatMessage(
    text: "Namaste! I'm Artha, your finance assistant.\n\n"
        'Ask me about this month, the last seven days, or the last six months.',
    isUser: false,
  );

  /// Asks the model and lets the last bubble grow while the answer comes in.
  /// This doesn't belong to the screen: the answer goes on if the user opens
  /// another tab.
  Future<void> send(String question) async {
    question = question.trim();
    final thinking = _ref.read(isThinkingProvider.notifier);
    if (question.isEmpty || thinking.state) return;

    final conversation = _conversation;
    state = [
      ...state,
      ChatMessage(text: question, isUser: true),
      const ChatMessage(text: '…', isUser: false),
    ];
    thinking.state = true;
    var answer = '';
    try {
      final pieces = _ref.read(aiServiceProvider).ask(question,
          settings: _ref.read(chatSettingsProvider),
          context: _ref.read(chatContextProvider));
      await for (final piece in pieces) {
        if (conversation != _conversation) return;
        answer += piece;
        _updateLast(answer);
      }
    } catch (e) {
      if (conversation != _conversation) return;
      final reason = e is AiException ? e.message : 'Something went wrong.';
      _updateLast('${answer.isEmpty ? '' : '$answer\n\n'}⚠️ $reason');
    } finally {
      if (conversation == _conversation) thinking.state = false;
    }
  }

  void _updateLast(String text) => state = [
        ...state.take(state.length - 1),
        ChatMessage(text: text, isUser: false),
      ];

  void clear() {
    _conversation++; // a running answer belongs to the old one and is dropped
    state = const [_welcome];
    _ref.read(isThinkingProvider.notifier).state = false;
  }
}

final chatProvider =
    StateNotifierProvider<ChatNotifier, List<ChatMessage>>(ChatNotifier.new);

/// True while an answer is coming in: the send button is off then
final isThinkingProvider = StateProvider<bool>((_) => false);

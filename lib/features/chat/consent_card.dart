import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/chat_settings.dart';
import '../../core/providers/ai_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../services/prompt_builder.dart';

/// What the user has to read and accept before the first question.
class ConsentCard extends ConsumerStatefulWidget {
  const ConsentCard({super.key});

  @override
  ConsumerState<ConsentCard> createState() => _ConsentCardState();
}

class _ConsentCardState extends ConsumerState<ConsentCard> {
  late final _address =
      TextEditingController(text: ref.read(chatSettingsProvider).address);
  String? _error;

  static const _sent = [
    'Your question',
    'Income, spending and categories of this month',
    'Totals of the last six months',
    'Payments of the last 7 days, the newest $maxPaymentsSent at most: '
        'date, name, amount, category',
  ];

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  void _agree() {
    if (ChatSettings.parseServer(_address.text) == null) {
      setState(() => _error = 'An address like 192.168.1.20');
    } else {
      ref.read(chatSettingsProvider.notifier).agree(_address.text);
    }
  }

  Future<void> _showText() async {
    final text = await ref
        .read(chatContextProvider)()
        .catchError((_) => 'The payments could not be read.');
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Sent with each question'),
        content: SingleChildScrollView(
            child: Text(text, style: const TextStyle(fontSize: 12))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const plain =
        TextStyle(fontSize: 13, height: 1.45, color: AppColors.textSecondary);

    return SingleChildScrollView(
      child: Card(
        margin: const EdgeInsets.all(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Before your first question',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              const Text(
                  'The answers come from a language model on your own laptop, '
                  'not from this phone. With each question Artha sends there:',
                  style: plain),
              const SizedBox(height: 10),
              for (final line in _sent)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2, right: 8),
                        child: Icon(Icons.arrow_upward_rounded,
                            size: 14, color: AppColors.purpleLight),
                      ),
                      Expanded(child: Text(line, style: plain)),
                    ],
                  ),
                ),
              const Text(
                  'Your messages, account digits and reference numbers are '
                  'never sent.',
                  style: plain),
              TextButton(
                onPressed: _showText,
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                child: const Text('Show the exact text'),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lock_open_outlined,
                        size: 18, color: AppColors.warning),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                          'The way to the laptop is not encrypted (plain '
                          'HTTP). Others in the same WiFi could read along, '
                          'so use it only at home.',
                          style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: AppColors.warning)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _address,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: 'Address of the laptop',
                  hintText: '192.168.1.20',
                  errorText: _error,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                    onPressed: _agree, child: const Text('Agree and start')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

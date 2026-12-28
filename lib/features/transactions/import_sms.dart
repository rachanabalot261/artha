import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/providers/transaction_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../services/sms_service.dart';

/// Reads the messages and says at the bottom of the screen what was found.
Future<void> importSms(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  void say(String text) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  try {
    final result = await ref.read(transactionActionsProvider).importSms();
    say(switch (result.added) {
      0 when result.found > 0 => 'All payments are here already',
      0 => 'No payments found in your messages',
      1 => '1 new payment',
      final n => '$n new payments',
    });
  } on SmsNotAllowedException {
    if (context.mounted) await _explainPermission(context);
  } catch (_) {
    say('The messages could not be read');
  }
}

Future<void> _explainPermission(BuildContext context) => showDialog(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Artha may not read SMS'),
        content: const Text(
          'You can allow it in the Android settings of the app, under '
          'Permissions.\n\n'
          'If Android calls it a restricted setting: tap the three dots at the '
          'top of that page and then "Allow restricted settings".',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Close')),
          TextButton(
              onPressed: () {
                Navigator.pop(dialog);
                openAppSettings();
              },
              child: const Text('Open settings')),
        ],
      ),
    );

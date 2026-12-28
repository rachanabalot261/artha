import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_state_provider.dart';
import '../../core/theme/app_theme.dart';

/// Shown when there is a database but its password can't be read.
class KeyMissingScreen extends ConsumerWidget {
  const KeyMissingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                const Icon(Icons.key_off_outlined,
                    size: 56, color: AppColors.warning),
                const SizedBox(height: 20),
                const Text("Artha can't open its database",
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                const Text(
                  'Your payments are still there, but the phone does not give '
                  'out their password. Restarting the phone may help.\n\n'
                  'If it stays like this, the payments can not be opened any '
                  "more. Clear the app's data in the Android settings and "
                  'import your messages again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                      height: 1.45),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => ref.read(appStateProvider.notifier).check(),
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

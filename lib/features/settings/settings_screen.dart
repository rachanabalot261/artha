import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/ai_provider.dart';
import '../../core/providers/app_state_provider.dart';
import '../../core/providers/transaction_provider.dart';
import '../../core/theme/app_theme.dart';
import '../transactions/import_sms.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final importing = ref.watch(isImportingProvider);
    final phoneLock = ref.watch(phoneLockProvider).valueOrNull ?? true;
    final chat = ref.watch(chatSettingsProvider);
    const next = Icon(Icons.chevron_right, color: AppColors.textMuted);
    const on =
        Icon(Icons.check_circle_outline, color: AppColors.income, size: 20);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Privacy status banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.income.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border:
                  Border.all(color: AppColors.income.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_user_outlined,
                    color: AppColors.income, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Encrypted on this phone',
                          style: TextStyle(
                              color: AppColors.income,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(
                        chat.agreed
                            ? 'Only the chat sends data, to your own laptop.'
                            : 'Nothing leaves this phone.',
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          const _SectionLabel('Data Import'),
          _SettingsCard(children: [
            _SettingsTile(
              icon: Icons.sms_outlined,
              color: AppColors.purple,
              title: 'Import from SMS',
              subtitle: 'Finds payments in the bank messages of the last '
                  '12 months',
              trailing: importing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.purple))
                  : next,
              onTap: importing ? null : () => importSms(context, ref),
            ),
          ]),

          const SizedBox(height: 24),
          const _SectionLabel('Security'),
          _SettingsCard(children: [
            if (phoneLock) ...[
              _SettingsTile(
                icon: Icons.lock_outlined,
                color: AppColors.expense,
                title: 'Lock Now',
                subtitle: 'Opens again with fingerprint, face or PIN',
                trailing: next,
                onTap: () => ref.read(appStateProvider.notifier).lock(),
              ),
              const _Divider(),
              const _SettingsTile(
                icon: Icons.timer_outlined,
                color: AppColors.warning,
                title: 'Auto-lock',
                subtitle: 'Locks after 30 seconds in the background',
                trailing: on,
              ),
            ] else
              const _SettingsTile(
                icon: Icons.lock_open_outlined,
                color: AppColors.expense,
                title: 'No lock',
                subtitle: 'Artha uses the screen lock of the phone, and this '
                    'phone has none',
                trailing: null,
              ),
            const _Divider(),
            const _SettingsTile(
              icon: Icons.storage_outlined,
              color: AppColors.income,
              title: 'Database Encryption',
              subtitle: 'AES-256 with SQLCipher, password protected by the '
                  'Android Keystore',
              trailing: on,
            ),
          ]),

          const SizedBox(height: 24),
          const _SectionLabel('AI'),
          _SettingsCard(children: [
            const _SettingsTile(
              icon: Icons.psychology_outlined,
              color: AppColors.purple,
              title: 'Model',
              subtitle: 'Phi-3 Mini, runs on your laptop with Ollama',
              trailing: null,
            ),
            const _Divider(),
            _SettingsTile(
              icon: Icons.wifi_outlined,
              color: AppColors.saving,
              title: 'Chat',
              subtitle: chat.agreed
                  ? 'Sends questions and a summary to ${chat.address}, not '
                      'encrypted'
                  : 'Off, nothing is sent. The Chat tab explains it.',
              trailing: chat.agreed
                  ? TextButton(
                      onPressed:
                          ref.read(chatSettingsProvider.notifier).withdraw,
                      child: const Text('Turn off'))
                  : null,
            ),
          ]),

          const SizedBox(height: 24),
          const _SectionLabel('About'),
          _SettingsCard(children: [
            _SettingsTile(
              icon: Icons.info_outline,
              color: AppColors.textMuted,
              title: 'Artha v1.0.0',
              subtitle: 'Licences of the open source parts',
              trailing: next,
              onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Artha',
                  applicationVersion: '1.0.0'),
            ),
          ]),

          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(text.toUpperCase(),
          style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1)),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  const _SettingsTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
      title: Text(title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
      trailing: trailing,
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) {
    return const Divider(height: 0, indent: 68, endIndent: 16);
  }
}

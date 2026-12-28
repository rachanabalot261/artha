import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Shown in place of data that could not be read
class LoadError extends StatelessWidget {
  final VoidCallback onRetry;
  const LoadError({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('The payments could not be read.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary)),
          TextButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

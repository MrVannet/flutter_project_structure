import 'package:flutter/material.dart';

import '../theme/app_color.dart';
import '../theme/app_font_size.dart';
import '../utils/extensions/context_extension.dart';
import 'app_button.dart';
import 'app_label.dart';

/// Shown in place of a page that could not load.
class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorView({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.error),
            const SizedBox(height: 16),
            AppLabel(
              text: message,
              fontSize: AppFontSizes.body,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            AppButton(
              text: context.tr('retry'),
              width: 200,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

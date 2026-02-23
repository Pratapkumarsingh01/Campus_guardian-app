import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'app_button.dart';

class ErrorDialog extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onRetry;
  final VoidCallback? onDismiss;

  const ErrorDialog({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
    this.onDismiss,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String message,
    VoidCallback? onRetry,
    VoidCallback? onDismiss,
  }) {
    return showDialog(
      context: context,
      builder: (context) => ErrorDialog(
        title: title,
        message: message,
        onRetry: onRetry,
        onDismiss: onDismiss,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      title: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      content: Text(
        message,
        style: const TextStyle(fontSize: 14),
      ),
      actions: [
        if (onRetry != null)
          AppButton(
            text: 'Retry',
            onPressed: () {
              Navigator.of(context).pop();
              onRetry?.call();
            },
            backgroundColor: AppTheme.primaryGreen,
          ),
        AppButton(
          text: onRetry != null ? 'Cancel' : 'OK',
          onPressed: () {
            Navigator.of(context).pop();
            onDismiss?.call();
          },
          isOutlined: true,
        ),
      ],
    );
  }
}


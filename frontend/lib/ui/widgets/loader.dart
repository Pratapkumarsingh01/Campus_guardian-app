import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class AppLoader extends StatelessWidget {
  final String? message;
  final Color? color;

  const AppLoader({
    super.key,
    this.message,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(
              color ?? AppTheme.primaryGreen,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(
              message!,
              style: TextStyle(
                color: color ?? AppTheme.primaryGreen,
                fontSize: 14,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AppOverlayLoader extends StatelessWidget {
  final Widget child;
  final bool isLoading;
  final String? message;

  const AppOverlayLoader({
    super.key,
    required this.child,
    required this.isLoading,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading)
          Container(
            color: Colors.black54,
            child: AppLoader(message: message),
          ),
      ],
    );
  }
}


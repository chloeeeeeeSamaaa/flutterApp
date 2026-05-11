import 'package:flutter/material.dart';
import '../../utils/app_constants.dart';
import '../../utils/theme_ext.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final VoidCallback? onTap;
  final Border? border;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.backgroundColor,
    this.onTap,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: padding ??
            const EdgeInsets.all(AppConstants.paddingM),
        decoration: BoxDecoration(
          // Use theme surface so cards are white in light mode
          color: backgroundColor ?? context.appSurface,
          borderRadius:
              BorderRadius.circular(AppConstants.radiusL),
          border: border ??
              Border.all(color: context.appBorder, width: 0.5),
        ),
        child: child,
      ),
    );
  }
}

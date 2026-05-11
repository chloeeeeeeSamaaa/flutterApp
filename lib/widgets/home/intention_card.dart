import 'package:flutter/material.dart';
import '../../models/intention_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/theme_ext.dart';
import '../common/app_card.dart';

class IntentionCard extends StatelessWidget {
  final IntentionModel? intention;
  final VoidCallback onTap;

  const IntentionCard({
    super.key,
    required this.intention,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasIntention = intention != null;
    final isCompleted = intention?.isCompleted ?? false;

    return AppCard(
      onTap: onTap,
      border: Border.all(
        color: isCompleted
            ? AppColors.success.withValues(alpha: 0.4)
            : hasIntention
                ? AppColors.accent.withValues(alpha: 0.3)
                : context.appBorder,
        width: 0.5,
      ),
      backgroundColor: isCompleted
          ? AppColors.successLight
          : hasIntention
              ? AppColors.accentGlow
              : context.appSurface,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isCompleted
                  ? AppColors.success.withValues(alpha: 0.2)
                  : AppColors.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppConstants.radiusM),
            ),
            child: Icon(
              isCompleted
                  ? Icons.check_circle_rounded
                  : Icons.wb_sunny_outlined,
              color: isCompleted ? AppColors.success : AppColors.accent,
              size: 20,
            ),
          ),
          const SizedBox(width: AppConstants.paddingM),

          // Text content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Today's Intention",
                  style: AppTextStyles.labelMedium,
                ),
                const SizedBox(height: 4),
                hasIntention
                    ? Text(
                        intention!.text,
                        style: AppTextStyles.bodyLarge.copyWith(
                          color: isCompleted
                              ? AppColors.success
                              : context.appTextPrim,
                          decoration: isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: AppColors.success,
                        ),
                      )
                    : Text(
                        'Tap to set your intention for today',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontStyle: FontStyle.italic,
                        ),
                      ),
              ],
            ),
          ),

          // Edit / add arrow
          if (!isCompleted)
            Icon(
              hasIntention
                  ? Icons.edit_outlined
                  : Icons.add_circle_outline_rounded,
              color: AppColors.accent,
              size: 20,
            ),
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/theme_ext.dart';

class StreakBadge extends StatelessWidget {
  final int streakDays;

  const StreakBadge({super.key, required this.streakDays});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: streakDays > 0
            ? AppColors.streakFireLight
            : context.appSurface,
        borderRadius: BorderRadius.circular(AppConstants.radiusCircle),
        border: Border.all(
          color: streakDays > 0
              ? AppColors.streakFire.withValues(alpha: 0.4)
              : context.appBorder,
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            color: streakDays > 0
                ? AppColors.streakFire
                : AppColors.textMuted,
            size: 16,
          ),
          const SizedBox(width: 4),
          Text(
            '$streakDays day${streakDays == 1 ? '' : 's'}',
            style: AppTextStyles.labelMedium.copyWith(
              color: streakDays > 0
                  ? AppColors.streakFire
                  : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
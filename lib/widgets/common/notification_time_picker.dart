import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/theme_ext.dart';

class NotificationTimePicker extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final TimeOfDay selectedTime;
  final bool isEnabled;
  final VoidCallback? onTap;

  const NotificationTimePicker({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.selectedTime,
    required this.isEnabled,
    this.onTap,
  });

  String get _formattedTime {
    final hour = selectedTime.hourOfPeriod == 0
        ? 12
        : selectedTime.hourOfPeriod;
    final minute =
        selectedTime.minute.toString().padLeft(2, '0');
    final period =
        selectedTime.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isEnabled ? onTap : null,
      behavior: HitTestBehavior.opaque,
      child: AnimatedOpacity(
        opacity: isEnabled ? 1.0 : 0.4,
        duration: AppConstants.animFast,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              vertical: AppConstants.paddingS),
          child: Row(
            children: [
              // Icon circle
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(
                      AppConstants.radiusM),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: AppConstants.paddingM),

              // Title + subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.bodyMedium
                          .copyWith(
                              color: context.appTextPrim),
                    ),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),

              // Time badge — tappable
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isEnabled
                      ? color.withValues(alpha: 0.12)
                      : context.appSurfEl,
                  borderRadius: BorderRadius.circular(
                      AppConstants.radiusCircle),
                  border: Border.all(
                    color: isEnabled
                        ? color.withValues(alpha: 0.4)
                        : context.appBorder,
                    width: 0.5,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formattedTime,
                      style: AppTextStyles.labelMedium
                          .copyWith(
                        color: isEnabled
                            ? color
                            : AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.edit_rounded,
                      size: 12,
                      color: isEnabled
                          ? color
                          : AppColors.textMuted,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
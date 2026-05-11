import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/goal_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/haptics.dart';
import '../../utils/theme_ext.dart';
import '../common/error_snackbar.dart';

class GoalPickerSheet extends StatefulWidget {
  const GoalPickerSheet({super.key});

  @override
  State<GoalPickerSheet> createState() =>
      _GoalPickerSheetState();
}

class _GoalPickerSheetState extends State<GoalPickerSheet> {
  late int _selectedMinutes;

  @override
  void initState() {
    super.initState();
    _selectedMinutes =
        context.read<GoalProvider>().dailyGoalMinutes;
  }

  Future<void> _save() async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;

    await Haptics.success();

    final success = await context.read<GoalProvider>().saveGoal(
          uid: uid,
          goalMinutes: _selectedMinutes,
        );

    if (!mounted) return;

    Navigator.pop(context);

    if (success) {
      ErrorSnackbar.showSuccess(
        context,
        'Daily goal set to $_selectedMinutes minutes!',
      );
    } else {
      ErrorSnackbar.show(context, 'Failed to save goal.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final goalProv = context.watch<GoalProvider>();
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: context.appSurface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppConstants.radiusXL),
            ),
          ),
          child: Column(
            children: [
              // ── Handle bar ─────────────────────────────
              const SizedBox(height: AppConstants.paddingM),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.appBorder,
                    borderRadius: BorderRadius.circular(
                        AppConstants.radiusCircle),
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.paddingL),

              // ── Title ───────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingL),
                child: Row(
                  children: [
                    const Icon(Icons.timer_outlined,
                        color: AppColors.accent, size: 22),
                    const SizedBox(
                        width: AppConstants.paddingS),
                    Text('Daily Focus Goal',
                        style: AppTextStyles.titleLarge),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.paddingS),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingL),
                child: Text(
                  'How many minutes of deep work do you want to log each day?',
                  style: AppTextStyles.bodyMedium,
                ),
              ),
              const SizedBox(height: AppConstants.paddingL),

              // ── Scrollable options list ─────────────────
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.paddingL),
                  itemCount: GoalProvider.goalOptions.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(
                          height: AppConstants.paddingS),
                  itemBuilder: (_, index) {
                    final option =
                        GoalProvider.goalOptions[index];
                    final isSelected =
                        option.minutes == _selectedMinutes;

                    return GestureDetector(
                      onTap: () async {
                        await Haptics.selection();
                        setState(() =>
                            _selectedMinutes = option.minutes);
                      },
                      child: AnimatedContainer(
                        duration: AppConstants.animFast,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppConstants.paddingM,
                          vertical: AppConstants.paddingM,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.accentGlow
                              : context.appSurfEl,
                          borderRadius: BorderRadius.circular(
                              AppConstants.radiusL),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.accent
                                : context.appBorder,
                            width: isSelected ? 1.5 : 0.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(option.emoji,
                                style: const TextStyle(
                                    fontSize: 24)),
                            const SizedBox(
                                width: AppConstants.paddingM),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    option.label,
                                    style: AppTextStyles
                                        .titleSmall
                                        .copyWith(
                                      color: isSelected
                                          ? AppColors
                                              .accentLight
                                          : context
                                              .appTextPrim,
                                    ),
                                  ),
                                  Text(
                                    option.description,
                                    style: AppTextStyles
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            AnimatedOpacity(
                              opacity: isSelected ? 1 : 0,
                              duration: AppConstants.animFast,
                              child: const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.accent,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // ── Save button — always visible at bottom ──
              Container(
                padding: EdgeInsets.fromLTRB(
                  AppConstants.paddingL,
                  AppConstants.paddingM,
                  AppConstants.paddingL,
                  bottomPadding + AppConstants.paddingL,
                ),
                decoration: BoxDecoration(
                  color: context.appSurface,
                  border: Border(
                    top: BorderSide(
                        color: context.appBorder, width: 0.5),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed:
                        goalProv.isSaving ? null : _save,
                    child: goalProv.isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Set Goal — $_selectedMinutes mins',
                          ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
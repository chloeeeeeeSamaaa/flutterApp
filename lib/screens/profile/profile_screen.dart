import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/auth_provider.dart';
import '../../providers/streak_provider.dart';
import '../../providers/goal_provider.dart';
import '../../services/notification_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/theme_ext.dart';
import '../../utils/helpers.dart';
import '../../utils/haptics.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/error_snackbar.dart';
import '../../widgets/common/profile_avatar.dart';
import '../../widgets/home/goal_picker_sheet.dart';
import '../welcome/welcome_screen.dart';
import '../../widgets/common/notification_time_picker.dart';
import '../../providers/theme_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notificationsEnabled = false;
  TimeOfDay _morningTime =
    const TimeOfDay(hour: 8, minute: 0);
TimeOfDay _eveningTime =
    const TimeOfDay(hour: 20, minute: 0);
bool _isScheduling = false;
  final _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadPrefs();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _loadStreak());
  }

 Future<void> _loadPrefs() async {
  final prefs = await SharedPreferences.getInstance();
  setState(() {
    _notificationsEnabled = prefs.getBool(
            AppConstants.prefNotificationsEnabled) ??
        false;
  });

  // Load saved times — convert raw [hour, minute] to TimeOfDay here
  final morning = await NotificationService()
      .getSavedMorningTimeRaw();
  final evening = await NotificationService()
      .getSavedEveningTimeRaw();

  if (mounted) {
    setState(() {
      _morningTime =
          TimeOfDay(hour: morning[0], minute: morning[1]);
      _eveningTime =
          TimeOfDay(hour: evening[0], minute: evening[1]);
    });
  }
}

  Future<void> _loadStreak() async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;
    await context.read<StreakProvider>().loadStreak(uid);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // Show photo picker options
  void _showPhotoOptions() {
    final auth = context.read<AuthProvider>();
    final hasPhoto = auth.user?.photoUrl != null &&
        auth.user!.photoUrl!.isNotEmpty;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppConstants.radiusXL),
        ),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.paddingL,
            vertical: AppConstants.paddingL,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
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

              Text('Profile Photo',
                  style: AppTextStyles.titleLarge),
              const SizedBox(height: AppConstants.paddingL),

              // Choose from gallery
              _PhotoOptionTile(
                icon: Icons.photo_library_outlined,
                label: 'Choose from Gallery',
                onTap: () async {
                  Navigator.pop(context);
                  await _uploadPhoto(fromCamera: false);
                },
              ),
              const SizedBox(height: AppConstants.paddingS),

              // Take photo
              _PhotoOptionTile(
                icon: Icons.camera_alt_outlined,
                label: 'Take a Photo',
                onTap: () async {
                  Navigator.pop(context);
                  await _uploadPhoto(fromCamera: true);
                },
              ),

              // Remove photo (only if has photo)
              if (hasPhoto) ...[
                const SizedBox(height: AppConstants.paddingS),
                _PhotoOptionTile(
                  icon: Icons.delete_outline_rounded,
                  label: 'Remove Photo',
                  color: AppColors.error,
                  onTap: () async {
                    Navigator.pop(context);
                    await _removePhoto();
                  },
                ),
              ],

              const SizedBox(height: AppConstants.paddingM),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _uploadPhoto({required bool fromCamera}) async {
    final auth = context.read<AuthProvider>();
    final success = await auth.uploadProfilePicture(
        fromCamera: fromCamera);

    if (!mounted) return;
    if (success) {
      ErrorSnackbar.showSuccess(
          context, 'Profile photo updated!');
    } else {
      ErrorSnackbar.show(
          context, 'Failed to update photo.');
    }
  }

  Future<void> _removePhoto() async {
    final auth = context.read<AuthProvider>();
    await auth.removeProfilePicture();
    if (mounted) {
      ErrorSnackbar.showSuccess(
          context, 'Photo removed.');
    }
  }

  // Show name edit sheet
  void _showEditNameSheet() {
    final user = context.read<AuthProvider>().user;
    _nameController.text = user?.displayName ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppConstants.radiusXL),
        ),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          left: AppConstants.paddingL,
          right: AppConstants.paddingL,
          top: AppConstants.paddingL,
          bottom: MediaQuery.of(context).viewInsets.bottom +
              AppConstants.paddingXL,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
            Text('Edit Display Name',
                style: AppTextStyles.titleLarge),
            const SizedBox(height: AppConstants.paddingL),
            TextField(
              controller: _nameController,
              autofocus: true,
              style: AppTextStyles.bodyLarge,
              decoration: InputDecoration(
                labelText: 'Display Name',
                hintText: 'Your name',
                filled: true,
                fillColor: context.appSurfEl,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(
                      AppConstants.radiusM),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(
                      AppConstants.radiusM),
                  borderSide: const BorderSide(
                      color: AppColors.accent, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: AppConstants.paddingL),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (_nameController.text.trim().isEmpty)
                    return;

                  final auth = context.read<AuthProvider>();
                  final success = await auth.updateDisplayName(
                      _nameController.text);

                  if (!mounted) return;
                  Navigator.pop(context);

                  if (success) {
                    ErrorSnackbar.showSuccess(
                        context, 'Name updated!');
                  } else {
                    ErrorSnackbar.show(
                        context, 'Failed to update name.');
                  }
                },
                child: const Text('Save Name'),
              ),
            ),
          ],
        ),
      ),
    );
  }

    // Pick morning reminder time
Future<void> _pickMorningTime() async {
  final picked = await showTimePicker(
    context: context,
    initialTime: _morningTime,
    helpText: 'Morning Intention Reminder',
  );

  if (picked == null || !mounted) return;

  setState(() {
    _morningTime = picked;
    _isScheduling = true;
  });

  await NotificationService().scheduleMorningReminder(
    hour: picked.hour,
    minute: picked.minute,
  );

  setState(() => _isScheduling = false);

  if (mounted) {
    ErrorSnackbar.showSuccess(
      context,
      'Morning reminder set for ${_formatTime(picked)}',
    );
  }
}

// Pick evening reminder time
Future<void> _pickEveningTime() async {
  final picked = await showTimePicker(
    context: context,
    initialTime: _eveningTime,
    helpText: 'Evening Reflection Reminder',
  );

  if (picked == null || !mounted) return;

  setState(() {
    _eveningTime = picked;
    _isScheduling = true;
  });

  await NotificationService().scheduleEveningReminder(
    hour: picked.hour,
    minute: picked.minute,
  );

  setState(() => _isScheduling = false);

  if (mounted) {
    ErrorSnackbar.showSuccess(
      context,
      'Evening reminder set for ${_formatTime(picked)}',
    );
  }
}

// Format TimeOfDay to readable string
String _formatTime(TimeOfDay time) {
  final hour =
      time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
  final minute = time.minute.toString().padLeft(2, '0');
  final period =
      time.period == DayPeriod.am ? 'AM' : 'PM';
  return '$hour:$minute $period';
}

  Future<void> _toggleNotifications(bool value) async {
    await Haptics.selection();
    setState(() => _notificationsEnabled = value);

    if (value) {
      await NotificationService().scheduleMorningReminder();
      await NotificationService().scheduleEveningReminder();
      if (mounted) {
        ErrorSnackbar.showSuccess(
            context, 'Daily reminders enabled!');
      }
    } else {
      await NotificationService().cancelReminders();
      if (mounted) {
        ErrorSnackbar.showSuccess(
            context, 'Reminders turned off.');
      }
    }
  }

  Future<void> _signOut() async {
    await Haptics.medium();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(AppConstants.radiusL),
        ),
        title: Text('Sign Out?',
            style: AppTextStyles.titleMedium),
        content: Text(
          'You will be returned to the welcome screen.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Sign Out',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await context.read<AuthProvider>().logout();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const WelcomeScreen(),
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
          transitionDuration: AppConstants.animSlow,
        ),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final streak = context.watch<StreakProvider>().streak;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── Header ──────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.paddingL,
                  AppConstants.paddingL,
                  AppConstants.paddingL,
                  AppConstants.paddingM,
                ),
                child: Text('Profile',
                    style: AppTextStyles.displayMedium),
              ),
            ),

            // ── Avatar + Name card ────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingL),
                child: AppCard(
                  child: Column(
                    children: [
                      // Avatar — centered, large
                      ProfileAvatar(
                        localPhotoPath: auth.localPhotoPath,
                        photoVersion: auth.photoVersion,
                        photoUrl: user?.photoUrl,
                        displayName:
                            user?.displayName ?? 'User',
                        size: 96,
                        onTap: _showPhotoOptions,
                        showEditBadge: true,
                        isUploading: auth.isUploadingPhoto,
                        uploadProgress: auth.uploadProgress,
                      ),

                      const SizedBox(
                          height: AppConstants.paddingM),

                      // Name row with edit icon
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          Text(
                            user?.displayName ?? 'Focus User',
                            style: AppTextStyles.titleLarge,
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: _showEditNameSheet,
                            child: const Icon(
                              Icons.edit_outlined,
                              color: AppColors.textMuted,
                              size: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? '',
                        style: AppTextStyles.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Member since ${_formatJoinDate(user?.createdAt)}',
                        style: AppTextStyles.bodySmall
                            .copyWith(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                      ),

                      const SizedBox(
                          height: AppConstants.paddingM),

                      // Change photo button
                      OutlinedButton.icon(
                        icon: const Icon(
                            Icons.camera_alt_outlined,
                            size: 16),
                        label: Text(
                          user?.photoUrl != null &&
                                  user!.photoUrl!.isNotEmpty
                              ? 'Change Photo'
                              : 'Add Profile Photo',
                        ),
                        onPressed: auth.isUploadingPhoto
                            ? null
                            : _showPhotoOptions,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.accent,
                          side: const BorderSide(
                              color: AppColors.accent,
                              width: 1),
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal:
                                AppConstants.paddingL,
                            vertical: AppConstants.paddingS,
                          ),
                        ),
                      ),

                      // Upload progress bar
                      if (auth.isUploadingPhoto) ...[
                        const SizedBox(
                            height: AppConstants.paddingM),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                              AppConstants.radiusCircle),
                          child: LinearProgressIndicator(
                            value: auth.uploadProgress,
                            backgroundColor: context.appBorder,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.accent),
                            minHeight: 4,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Uploading ${(auth.uploadProgress * 100).round()}%',
                          style:
                              AppTextStyles.bodySmall.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(
                child:
                    SizedBox(height: AppConstants.paddingM)),

            // ── Quick Stats ──────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingL),
                child: Row(
                  children: [
                    _QuickStat(
                      label: 'Streak',
                      value:
                          '${streak?.currentStreak ?? 0}🔥',
                    ),
                    const SizedBox(
                        width: AppConstants.paddingS),
                    _QuickStat(
                      label: 'Total Hours',
                      value:
                          '${streak?.formattedHours ?? '0.0'}h',
                    ),
                    const SizedBox(
                        width: AppConstants.paddingS),
                    _QuickStat(
                      label: 'Sessions',
                      value:
                          '${streak?.totalSessions ?? 0}',
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(
                child:
                    SizedBox(height: AppConstants.paddingM)),

            // ── Settings ─────────────────────────────────
            // ── Settings ─────────────────────────────────────────────
SliverToBoxAdapter(
  child: Padding(
    padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingL),
    child: AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Settings',
              style: AppTextStyles.titleSmall),
          const SizedBox(height: AppConstants.paddingM),

          // ── Notifications master toggle ──────────────
          _SettingRow(
            icon: Icons.notifications_outlined,
            label: 'Daily Reminders',
            subtitle: _notificationsEnabled
                ? 'Tap times below to change'
                : 'Enable to set reminder times',
            trailing: Switch(
              value: _notificationsEnabled,
              onChanged: _toggleNotifications,
              activeThumbColor: Colors.white,
              activeTrackColor: AppColors.accent,
              inactiveTrackColor:
                  context.appSurfEl,
            ),
          ),

          // ── Time pickers (shown when enabled) ────────
          AnimatedCrossFade(
            duration: AppConstants.animMedium,
            crossFadeState: _notificationsEnabled
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Column(
              children: [
                Container(
                  height: 0.5,
                  margin: const EdgeInsets.symmetric(
                      vertical: AppConstants.paddingS),
                  color: context.appBorder,
                ),

                // Morning time picker
                NotificationTimePicker(
                  title: 'Morning Intention',
                  subtitle: 'Daily intention reminder',
                  icon: Icons.wb_sunny_outlined,
                  color: AppColors.warning,
                  selectedTime: _morningTime,
                  isEnabled: _notificationsEnabled,
                  onTap: _pickMorningTime,
                ),

                Container(
                  height: 0.5,
                  margin: const EdgeInsets.symmetric(
                      vertical: AppConstants.paddingS),
                  color: context.appBorder,
                ),

                // Evening time picker
                NotificationTimePicker(
                  title: 'Evening Reflection',
                  subtitle: 'Reflection reminder',
                  icon: Icons.nightlight_outlined,
                  color: AppColors.accent,
                  selectedTime: _eveningTime,
                  isEnabled: _notificationsEnabled,
                  onTap: _pickEveningTime,
                ),

                // Scheduling indicator
                if (_isScheduling)
                  Padding(
                    padding: const EdgeInsets.only(
                        top: AppConstants.paddingS),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            color: AppColors.accent,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Saving reminder time...',
                          style: AppTextStyles.bodySmall
                              .copyWith(
                                  color: AppColors.accent),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            secondChild: const SizedBox.shrink(),
          ),

          const _SettingDivider(),

          // ── Daily focus goal ─────────────────────────
          Consumer<GoalProvider>(
            builder: (context, goalProv, _) =>
                _SettingRow(
              icon: Icons.timer_outlined,
              label: 'Daily Focus Goal',
              subtitle:
                  '${goalProv.dailyGoalMinutes} minutes per day',
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
                size: 18,
              ),
              onTap: () {
                final user =
                    context.read<AuthProvider>().user;
                if (user != null) {
                  context
                      .read<GoalProvider>()
                      .loadFromUser(
                          user.dailyGoalMinutes);
                }
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) =>
                      const GoalPickerSheet(),
                );
              },
            ),
          ),
          const _SettingDivider(),

// Theme toggle
Consumer<ThemeProvider>(
  builder: (context, themeProv, _) => _SettingRow(
    icon: themeProv.isDarkMode
        ? Icons.dark_mode_rounded
        : Icons.light_mode_rounded,
    label: themeProv.isDarkMode
        ? 'Dark Mode'
        : 'Light Mode',
    subtitle: themeProv.isDarkMode
        ? 'Switch to light mode'
        : 'Switch to dark mode',
    trailing: GestureDetector(
      onTap: () async {
        await themeProv.toggleTheme();
      },
      child: AnimatedContainer(
        duration: AppConstants.animMedium,
        width: 56,
        height: 30,
        decoration: BoxDecoration(
          color: themeProv.isDarkMode
              ? AppColors.accent
              : const Color(0xFFE0E0E8),
          borderRadius: BorderRadius.circular(
              AppConstants.radiusCircle),
        ),
        child: Stack(
          children: [
            AnimatedPositioned(
              duration: AppConstants.animMedium,
              curve: Curves.easeOutBack,
              left: themeProv.isDarkMode ? 28 : 2,
              top: 2,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black
                          .withValues(alpha: 0.15),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    themeProv.isDarkMode
                        ? Icons.nightlight_rounded
                        : Icons.wb_sunny_rounded,
                    size: 14,
                    color: themeProv.isDarkMode
                        ? AppColors.accent
                        : AppColors.warning,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
),
        ],
      ),
    ),
  ),
),

            const SliverToBoxAdapter(
                child:
                    SizedBox(height: AppConstants.paddingM)),

            // ── About ─────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingL),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text('About',
                          style: AppTextStyles.titleSmall),
                      const SizedBox(
                          height: AppConstants.paddingM),
                      _SettingRow(
                        icon: Icons.info_outline_rounded,
                        label: 'App Version',
                        subtitle: '1.0.0',
                        trailing: const SizedBox.shrink(),
                      ),
                      const _SettingDivider(),
                      _SettingRow(
                        icon: Icons.privacy_tip_outlined,
                        label: 'Privacy',
                        subtitle:
                            'Your data is private and secure',
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textMuted,
                          size: 18,
                        ),
                      ),
                      const _SettingDivider(),
                      _SettingRow(
                        icon: Icons.star_outline_rounded,
                        label: 'Rate the App',
                        subtitle: 'Enjoying Zenith?',
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textMuted,
                          size: 18,
                        ),
                        onTap: () {},
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(
                child:
                    SizedBox(height: AppConstants.paddingM)),

            // ── Sign out ──────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingL),
                child: CustomButton(
                  label: 'Sign Out',
                  isOutlined: true,
                  onPressed: _signOut,
                ),
              ),
            ),

            const SliverToBoxAdapter(
                child: SizedBox(
                    height: AppConstants.paddingXXL)),
          ],
        ),
      ),
    );
  }

  String _formatJoinDate(DateTime? date) {
    if (date == null) return 'recently';
    return Helpers.formatDate(date);
  }
}

// ── Small helpers ──────────────────────────────────────────

class _PhotoOptionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _PhotoOptionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.appTextPrim;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.paddingM,
          vertical: AppConstants.paddingM,
        ),
        decoration: BoxDecoration(
          color: context.appSurfEl,
          borderRadius:
              BorderRadius.circular(AppConstants.radiusM),
        ),
        child: Row(
          children: [
            Icon(icon, color: c, size: 20),
            const SizedBox(width: AppConstants.paddingM),
            Text(
              label,
              style: AppTextStyles.bodyMedium
                  .copyWith(color: c),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickStat extends StatelessWidget {
  final String label;
  final String value;

  const _QuickStat(
      {required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppConstants.paddingM),
        decoration: BoxDecoration(
          color: context.appSurface,
          borderRadius:
              BorderRadius.circular(AppConstants.radiusL),
          border: Border.all(
              color: context.appBorder, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: AppTextStyles.titleMedium
                    .copyWith(fontSize: 18)),
            const SizedBox(height: 2),
            Text(label, style: AppTextStyles.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  const _SettingRow({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            vertical: AppConstants.paddingS),
        child: Row(
          children: [
            Icon(icon, color: AppColors.accent, size: 20),
            const SizedBox(width: AppConstants.paddingM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: AppTextStyles.bodyMedium
                          .copyWith(
                              color: context.appTextPrim)),
                  Text(subtitle,
                      style: AppTextStyles.bodySmall),
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _SettingDivider extends StatelessWidget {
  const _SettingDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 0.5,
      margin: const EdgeInsets.symmetric(
          vertical: AppConstants.paddingS),
      color: context.appBorder,
    );
  }
}
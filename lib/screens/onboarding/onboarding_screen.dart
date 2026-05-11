import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/theme_ext.dart';
import '../../widgets/common/custom_button.dart';
import '../welcome/welcome_screen.dart';

class OnboardingPage {
  final String emoji;
  final String title;
  final String description;
  final Color accentColor;

  const OnboardingPage({
    required this.emoji,
    required this.title,
    required this.description,
    required this.accentColor,
  });
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() =>
      _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  static const List<OnboardingPage> _pages = [
    OnboardingPage(
      emoji: '🎯',
      title: 'Set Your Daily Intention',
      description:
          'Each morning, write down the one thing that will make today a success. Clarity creates focus.',
      accentColor: AppColors.accent,
    ),
    OnboardingPage(
      emoji: '⚡',
      title: 'Log Deep Work Sessions',
      description:
          'Use the built-in Pomodoro timer to log focused work blocks. Every session counts toward your streak.',
      accentColor: AppColors.accentLight,
    ),
    OnboardingPage(
      emoji: '🌙',
      title: 'Reflect Every Evening',
      description:
          'End each day with a private reflection. Track your mood, celebrate wins, and plan improvements.',
      accentColor: AppColors.success,
    ),
    OnboardingPage(
      emoji: '🔥',
      title: 'Build Unbreakable Streaks',
      description:
          'Consistency is the ultimate superpower. Watch your streak grow day by day and never break the chain.',
      accentColor: AppColors.streakFire,
    ),
    OnboardingPage(
      emoji: '🏆',
      title: 'Join Community Challenges',
      description:
          'Optionally join public focus challenges. Compete on the leaderboard and push your limits.',
      accentColor: AppColors.warning,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));

    _animController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() => _currentPage = page);
    _animController.forward(from: 0);
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: AppConstants.animMedium,
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefOnboardingDone, true);

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const WelcomeScreen(),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: AppConstants.animSlow,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_currentPage];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.all(
                    AppConstants.paddingM),
                child: TextButton(
                  onPressed: _finish,
                  child: Text(
                    'Skip',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ),

            // Page content
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: _onPageChanged,
                itemCount: _pages.length,
                itemBuilder: (_, index) {
                  return _OnboardingPage(
                    page: _pages[index],
                    fadeAnimation: _fadeAnimation,
                    slideAnimation: _slideAnimation,
                    isActive: index == _currentPage,
                  );
                },
              ),
            ),

            // Dots + button
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.paddingL,
                AppConstants.paddingM,
                AppConstants.paddingL,
                AppConstants.paddingXL,
              ),
              child: Column(
                children: [
                  // Page dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _pages.length,
                      (i) => AnimatedContainer(
                        duration: AppConstants.animFast,
                        margin: const EdgeInsets.symmetric(
                            horizontal: 4),
                        width: i == _currentPage ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _currentPage
                              ? page.accentColor
                              : context.appBorder,
                          borderRadius: BorderRadius.circular(
                              AppConstants.radiusCircle),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppConstants.paddingXL),

                  // Next / Get Started button
                  CustomButton(
                    label: _currentPage == _pages.length - 1
                        ? 'Get Started'
                        : 'Next',
                    icon: _currentPage == _pages.length - 1
                        ? Icons.rocket_launch_rounded
                        : Icons.arrow_forward_rounded,
                    onPressed: _nextPage,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  final OnboardingPage page;
  final Animation<double> fadeAnimation;
  final Animation<Offset> slideAnimation;
  final bool isActive;

  const _OnboardingPage({
    required this.page,
    required this.fadeAnimation,
    required this.slideAnimation,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: fadeAnimation,
      child: SlideTransition(
        position: slideAnimation,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.paddingXL),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Emoji in glowing circle
              AnimatedContainer(
                duration: AppConstants.animMedium,
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: page.accentColor.withOpacity(0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: page.accentColor.withOpacity(0.3),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: page.accentColor.withOpacity(0.15),
                      blurRadius: 32,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    page.emoji,
                    style: const TextStyle(fontSize: 52),
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.paddingXXL),

              // Title
              Text(
                page.title,
                style: AppTextStyles.displayMedium.copyWith(
                  fontSize: 28,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppConstants.paddingL),

              // Description
              Text(
                page.description,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.7,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import '../../utils/app_constants.dart';
import '../../utils/theme_ext.dart';

// Animated shimmer skeleton for loading states
class SkeletonLoader extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const SkeletonLoader({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius = AppConstants.radiusM,
  });

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.3, end: 0.7).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: context.appSurfEl
              .withValues(alpha: _animation.value),
          borderRadius:
              BorderRadius.circular(widget.borderRadius),
        ),
      ),
    );
  }
}

// Pre-built skeleton layouts for each screen
class SkeletonCard extends StatelessWidget {
  final int lines;

  const SkeletonCard({super.key, this.lines = 3});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingM),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius:
            BorderRadius.circular(AppConstants.radiusL),
        border:
            Border.all(color: context.appBorder, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SkeletonLoader(
                  width: 40,
                  height: 40,
                  borderRadius: AppConstants.radiusM),
              const SizedBox(width: AppConstants.paddingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SkeletonLoader(
                        width: 120, height: 14),
                    const SizedBox(height: 6),
                    SkeletonLoader(
                        width: double.infinity, height: 12),
                  ],
                ),
              ),
            ],
          ),
          if (lines > 1) ...[
            const SizedBox(height: AppConstants.paddingM),
            ...List.generate(
              lines - 1,
              (i) => Padding(
                padding: const EdgeInsets.only(
                    bottom: AppConstants.paddingS),
                child: SkeletonLoader(
                  width: i == lines - 2
                      ? MediaQuery.of(context).size.width * 0.6
                      : double.infinity,
                  height: 12,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class SkeletonTodayScreen extends StatelessWidget {
  const SkeletonTodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  SkeletonLoader(width: 80, height: 12),
                  SizedBox(height: 6),
                  SkeletonLoader(width: 140, height: 20),
                ],
              ),
              const SkeletonLoader(
                  width: 80, height: 28, borderRadius: 20),
            ],
          ),
          const SizedBox(height: AppConstants.paddingXL),

          // Progress ring placeholder
          Center(
            child: const SkeletonLoader(
              width: 200,
              height: 200,
              borderRadius: 100,
            ),
          ),
          const SizedBox(height: AppConstants.paddingL),

          // Stats row
          Row(
            children: const [
              Expanded(
                  child: SkeletonLoader(
                      height: 36, borderRadius: 20)),
              SizedBox(width: 8),
              Expanded(
                  child: SkeletonLoader(
                      height: 36, borderRadius: 20)),
            ],
          ),
          const SizedBox(height: AppConstants.paddingL),

          // Cards
          const SkeletonCard(lines: 2),
          const SizedBox(height: AppConstants.paddingM),
          const SkeletonCard(lines: 3),
          const SizedBox(height: AppConstants.paddingM),
          const SkeletonCard(lines: 3),
        ],
      ),
    );
  }
}

class SkeletonListScreen extends StatelessWidget {
  final int count;

  const SkeletonListScreen({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonLoader(width: 160, height: 28),
          const SizedBox(height: AppConstants.paddingL),
          ...List.generate(
            count,
            (i) => const Padding(
              padding: EdgeInsets.only(
                  bottom: AppConstants.paddingM),
              child: SkeletonCard(lines: 3),
            ),
          ),
        ],
      ),
    );
  }
}
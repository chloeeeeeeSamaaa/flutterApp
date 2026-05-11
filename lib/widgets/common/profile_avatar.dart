import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/theme_ext.dart';

class ProfileAvatar extends StatelessWidget {
  /// Local on-device file path — preferred over [photoUrl].
  final String? localPhotoPath;

  /// Incremented on each upload — used as a ValueKey to bust Flutter's ImageCache.
  final int? photoVersion;

  /// Remote network URL — fallback when no local photo exists.
  final String? photoUrl;

  final String displayName;
  final double size;
  final VoidCallback? onTap;
  final bool showEditBadge;
  final bool isUploading;
  final double uploadProgress;

  const ProfileAvatar({
    super.key,
    required this.displayName,
    this.localPhotoPath,
    this.photoVersion,
    this.photoUrl,
    this.size = 64,
    this.onTap,
    this.showEditBadge = false,
    this.isUploading = false,
    this.uploadProgress = 0,
  });

  String get _initial => displayName.isNotEmpty
      ? displayName[0].toUpperCase()
      : '?';

  Widget _buildImageContent() {
    // 1. Local file takes priority (unique per account)
    if (localPhotoPath != null &&
        localPhotoPath!.isNotEmpty) {
      return Image.file(
        File(localPhotoPath!),
        key: ValueKey(photoVersion ?? 0),
        fit: BoxFit.cover,
        width: size,
        height: size,
        errorBuilder: (_, __, ___) =>
            _InitialAvatar(initial: _initial, size: size),
      );
    }

    // 2. Fall back to cached network image (legacy / other devices)
    if (photoUrl != null && photoUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: photoUrl!,
        fit: BoxFit.cover,
        width: size,
        height: size,
        placeholder: (_, __) =>
            _InitialAvatar(initial: _initial, size: size),
        errorWidget: (_, __, ___) =>
            _InitialAvatar(initial: _initial, size: size),
      );
    }

    // 3. Initials placeholder
    return _InitialAvatar(initial: _initial, size: size);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          // Avatar circle
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: AppColors.accentGlow,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.accent,
                width: 2,
              ),
            ),
            child: ClipOval(child: _buildImageContent()),
          ),

          // Upload progress overlay
          if (isUploading)
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: SizedBox(
                    width: size * 0.5,
                    height: size * 0.5,
                    child: CircularProgressIndicator(
                      value: uploadProgress,
                      strokeWidth: 2.5,
                      color: AppColors.accent,
                      backgroundColor: context.appBorder,
                    ),
                  ),
                ),
              ),
            ),

          // Edit badge
          if (showEditBadge && !isUploading)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: size * 0.32,
                height: size * 0.32,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: context.appSurface,
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.camera_alt_rounded,
                  color: Colors.white,
                  size: size * 0.16,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InitialAvatar extends StatelessWidget {
  final String initial;
  final double size;

  const _InitialAvatar({
    required this.initial,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      color: AppColors.accentGlow,
      child: Center(
        child: Text(
          initial,
          style: AppTextStyles.displayMedium.copyWith(
            color: AppColors.accent,
            fontSize: size * 0.4,
          ),
        ),
      ),
    );
  }
}

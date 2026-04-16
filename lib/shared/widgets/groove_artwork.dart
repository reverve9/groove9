import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// 공유 아트워크 위젯 — 모든 화면에서 동일한 톤앤매너로 아트워크 표시
class GrooveArtwork extends StatelessWidget {
  final String? imageUrl;
  final double? width;
  final double? height;
  final double borderRadius;
  final IconData placeholderIcon;
  final double placeholderIconSize;

  const GrooveArtwork({
    super.key,
    this.imageUrl,
    this.width,
    this.height,
    this.borderRadius = AppRadius.md,
    this.placeholderIcon = Icons.music_note,
    this.placeholderIconSize = 32,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: imageUrl != null
            ? CachedNetworkImage(
                imageUrl: imageUrl!,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => _placeholder(),
              )
            : _placeholder(),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.placeholder,
      child: Icon(
        placeholderIcon,
        size: placeholderIconSize,
        color: AppColors.textSecondary,
      ),
    );
  }
}

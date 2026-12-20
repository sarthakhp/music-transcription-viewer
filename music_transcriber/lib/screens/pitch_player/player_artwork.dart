import 'package:flutter/material.dart';
import '../../design/app_colors.dart';

/// Square cover: the video thumbnail, or a tonal gradient with a music icon.
class PlayerArtwork extends StatelessWidget {
  final String? imageUrl;
  final double size;
  const PlayerArtwork({super.key, required this.imageUrl, required this.size});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.artFrom, c.artTo],
        ),
      ),
      child: Center(
          child: Icon(Icons.music_note_rounded,
              size: size * 0.38, color: c.accent.withValues(alpha: 0.7))),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
              color: c.accent.withValues(alpha: 0.12),
              blurRadius: 36,
              offset: const Offset(0, 14)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: imageUrl == null
            ? fallback
            : Image.network(imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
                loadingBuilder: (_, child, p) => p == null ? child : fallback),
      ),
    );
  }
}

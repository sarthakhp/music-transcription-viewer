import 'package:flutter/material.dart';

/// Tabular figures so digits never jitter while values update.
const tabularFigures = [FontFeature.tabularFigures()];

/// Colour tokens for the whole app (light and dark).
class AppColors {
  final Color bg, card, surface, accent, onAccent, soft, onSoft;
  final Color text, muted, track, seekBtn, seekBtnIcon, smallBtn, smallBtnIcon;
  final Color border, artFrom, artTo;

  const AppColors({
    required this.bg,
    required this.card,
    required this.surface,
    required this.accent,
    required this.onAccent,
    required this.soft,
    required this.onSoft,
    required this.text,
    required this.muted,
    required this.track,
    required this.seekBtn,
    required this.seekBtnIcon,
    required this.smallBtn,
    required this.smallBtnIcon,
    required this.border,
    required this.artFrom,
    required this.artTo,
  });

  static const light = AppColors(
    bg: Color(0xFFF3F5FA),
    card: Color(0xFFFFFFFF),
    surface: Color(0xFFE8ECF5),
    accent: Color(0xFF2E58E6),
    onAccent: Color(0xFFFFFFFF),
    soft: Color(0xFFDDE5FF),
    onSoft: Color(0xFF1B3CB0),
    text: Color(0xFF12151E),
    muted: Color(0xFF5C6478),
    track: Color(0xFFDCE2EF),
    seekBtn: Color(0xFFE4EAF7),
    seekBtnIcon: Color(0xFF1B2645),
    smallBtn: Color(0xFFECEFF7),
    smallBtnIcon: Color(0xFF1F273B),
    border: Color(0xFFE2E6F0),
    artFrom: Color(0xFFDDE5FF),
    artTo: Color(0xFFEEF2FC),
  );

  static const dark = AppColors(
    bg: Color(0xFF0E1117),
    card: Color(0xFF181C26),
    surface: Color(0xFF232938),
    accent: Color(0xFF7B9BFF),
    onAccent: Color(0xFF0C1A4D),
    soft: Color(0xFF1E2D5F),
    onSoft: Color(0xFFB9CAFF),
    text: Color(0xFFF1F4FA),
    muted: Color(0xFF9BA4B8),
    track: Color(0xFF2A3142),
    seekBtn: Color(0xFF232938),
    seekBtnIcon: Color(0xFFF1F4FA),
    smallBtn: Color(0xFF232938),
    smallBtnIcon: Color(0xFFF1F4FA),
    border: Color(0xFF2A3142),
    artFrom: Color(0xFF1E2D5F),
    artTo: Color(0xFF181C26),
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

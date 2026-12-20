import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../design/app_colors.dart';
import '../../design/app_icon_button.dart';
import '../../providers/theme_provider.dart';
import '../../services/cloud_upload/account_state.dart';
import 'account_panel.dart';

/// Floating home header: no strip, no border. Logo + name on the left, soft
/// round theme and account buttons on the right. Content scrolls under it.
class HomeTopBar extends StatelessWidget {
  final VoidCallback onCycleTheme;
  const HomeTopBar({super.key, required this.onCycleTheme});

  static const height = 64.0;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          Icon(Icons.graphic_eq_rounded, color: c.accent, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Music Transcriber',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: c.text)),
          ),
          Consumer<ThemeProvider>(
            builder: (context, theme, _) => AppIconButton(
              icon: theme.themeModeIcon,
              label: theme.themeModeTooltip,
              size: 44,
              background: c.card,
              foreground: c.text,
              onPressed: onCycleTheme,
            ),
          ),
          ListenableBuilder(
            listenable: AccountState.instance,
            builder: (context, _) {
              final email = AccountState.instance.email;
              if (email == null) return const SizedBox.shrink();
              return AppIconButton(
                icon: Icons.account_circle_rounded,
                label: 'Account',
                size: 44,
                background: c.card,
                foreground: c.text,
                onPressed: () => showAccountPanel(context, email),
              );
            },
          ),
        ]),
      ),
    );
  }
}

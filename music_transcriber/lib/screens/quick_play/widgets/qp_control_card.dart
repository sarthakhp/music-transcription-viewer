import 'package:flutter/material.dart';
import '../../../design/app_colors.dart';
import '../../../design/app_icon_button.dart';
import '../../../design/app_pill.dart';
import '../../../design/app_slider.dart';

/// Content of one pitch/speed card (put inside AppGroupCard): label + readout + reset, then
/// a - button, the slider and a + button.
class QpControlCard extends StatelessWidget {
  final String label, value, unit, resetLabel, minusLabel, plusLabel;
  final bool changed;
  final AppSlider slider;
  final VoidCallback onReset, onMinus, onPlus;
  final Widget? footer;

  const QpControlCard({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.changed,
    required this.slider,
    required this.onReset,
    required this.onMinus,
    required this.onPlus,
    required this.resetLabel,
    required this.minusLabel,
    required this.plusLabel,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(children: [
        Row(children: [
          Text(label,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w500, color: c.muted)),
          const SizedBox(width: 8),
          Text(value,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  fontFeatures: tabularFigures,
                  color: changed ? c.accent : c.text)),
          if (unit.isNotEmpty)
            Text(' $unit',
                style: TextStyle(fontSize: 13, color: c.muted)),
          const Spacer(),
          AppPill(
            label: 'Reset',
            icon: Icons.restart_alt_rounded,
            semanticLabel: resetLabel,
            active: changed,
            onTap: changed ? onReset : null,
          ),
        ]),
        Row(children: [
          AppIconButton(
              icon: Icons.remove_rounded,
              label: minusLabel,
              background: c.smallBtn,
              foreground: c.smallBtnIcon,
              onPressed: onMinus),
          Expanded(
              child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: slider)),
          AppIconButton(
              icon: Icons.add_rounded,
              label: plusLabel,
              background: c.smallBtn,
              foreground: c.smallBtnIcon,
              onPressed: onPlus),
        ]),
        ?footer,
    ]);
  }
}

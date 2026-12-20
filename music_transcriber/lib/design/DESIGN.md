# App design rules

One soft, rounded, blue-accented look. Build screens from `lib/design/`.
Do not invent raw buttons, dividers, or one-off colours. If a screen needs a
pattern we lack, add it here first, in the same soft style.

## Look
- Canvas is a soft cool off-white; content sits on white rounded cards.
  No pure-white backgrounds, dark grey bars, or thin divider lines.
- One calm blue accent for important actions and active states, a pale blue
  tint for selected pills and highlights. Do not wash the app into grey:
  accent and tint must keep marking what matters.
- Dark mode is the same layered feel, in deep blue-greys. Tokens: `AppColors`.
- Dark text for content, quieter text for labels.

## Shape
- Everything is generously rounded. No sharp or boxy corners.
- Related items stack in one group card (`AppGroupCard`): 4dp gap, 28dp outer
  corners, 10dp where items touch. Never draw lines between them.

## Size and space
- One main thing per screen stands out (hero button, title, or key value).
  Labels and helper text stay small.
- Live numbers (time, speed, pitch, counts) use `tabularFigures`.
- Generous space at the edges, between sections, and at the bottom above the
  phone's navigation area.
- Never fix the height of anything that holds text. Use minimum heights so
  larger text and wider screens (foldables, tablets) grow instead of clipping.
  Icons keep a 48dp tap area.

## Floating and glass
- Bottom bars, floating controls and overlay headers are lifted rounded pills
  (`AppFloatingBar`) that content scrolls under.
- Frosted glass (`AppGlass`) is only for those floating pieces. Never on
  content cards, reading areas or text backgrounds. Never stack glass on glass.
  Text over glass must stay crisp.

## Words and actions
- Plain everyday words. No jargon or abbreviations when a simple word works.
- Common actions are visible, one tap away, not hidden in menus or dots.
- Use familiar icons for universal actions. Anything changed shows an easy
  Reset or undo.
- Most-used actions sit in the bottom thumb zone (hero button, bottom bar).
  Occasional or secondary settings sit quieter and higher.
- Quick extra options open in a rounded bottom sheet (`showAppSheet`) with the
  previous screen peeking behind, not a full-page form or a cramped popup.

## Scannable
- Show status, progress and choices with cards, simple meters and short pills,
  not paragraphs. A card holds only what matters, with one or two actions.

## Motion
- Taps and state flips are gently bouncy (`Curves.easeOutBack`, press scale 0.94).

## Feel at home
- Keep our look, but let back gestures, system dialogs and scrolling behave
  the way the phone normally does.

## Building blocks (`lib/design/`)
| File | Use |
|---|---|
| `app_colors.dart` | colour tokens, `tabularFigures` |
| `app_top_bar.dart` | floating header, round back button, quiet title |
| `app_card.dart` | `AppCard`, `AppGroupCard` |
| `app_hero_button.dart` | main action, circle to rounded square on state |
| `app_icon_button.dart` | round soft button (minus, plus, skip) |
| `app_pill.dart` | chip: Reset, presets, filters |
| `app_slider.dart` | thick pill slider, normal or centered (fills from a middle value) |
| `app_glass.dart` | frosted surface for floating pieces only |
| `app_floating_bar.dart` | floating bottom pill bar |
| `app_sheet.dart` | rounded bottom sheet |

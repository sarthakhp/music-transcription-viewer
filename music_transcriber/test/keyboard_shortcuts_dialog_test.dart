import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_transcriber/screens/widgets/keyboard_shortcuts_dialog.dart';

Future<void> _open(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => KeyboardShortcutsDialog.show(context),
          child: const Text('open'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  test('every group has shortcuts and every key is named once', () {
    final keys = [for (final g in shortcutGroups) for (final r in g.rows) r.$1];
    expect(shortcutGroups, hasLength(3));
    expect(keys.toSet(), hasLength(keys.length));
    expect(keys, contains('Space'));
    expect(keys, contains('⌘⇧↑'));
  });

  testWidgets('wide screens show the three groups side by side', (tester) async {
    await _open(tester, const Size(1200, 900));
    expect(tester.takeException(), isNull);
    final first = tester.getTopLeft(find.text('PLAYBACK'));
    final second = tester.getTopLeft(find.text('CYCLE AND VIEW'));
    final third = tester.getTopLeft(find.text('PRACTICE'));
    expect(first.dy, second.dy);
    expect(second.dy, third.dy);
    expect(first.dx, lessThan(second.dx));
    expect(second.dx, lessThan(third.dx));
  });

  testWidgets('phone screens stack the groups and do not overflow', (tester) async {
    await _open(tester, const Size(390, 844));
    expect(tester.takeException(), isNull);
    final first = tester.getTopLeft(find.text('PLAYBACK'));
    final third = tester.getTopLeft(find.text('PRACTICE'));
    expect(third.dy, greaterThan(first.dy));
    expect(find.text('Got it'), findsOneWidget);
  });

  testWidgets('a short window scrolls instead of cutting off the last rows', (tester) async {
    await _open(tester, const Size(1000, 420));
    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.text('Got it'), findsOneWidget);
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Toggle tanpura drone'), findsOneWidget);
  });
}

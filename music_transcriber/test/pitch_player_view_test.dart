import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_transcriber/screens/pitch_player/pitch_player_view.dart';

void main() {
  Future<void> pump(WidgetTester t, {
    int semitones = 0,
    double speed = 1.0,
    Duration position = const Duration(seconds: 30),
    required List<String> log,
  }) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PitchPlayerView(
          title: 'A very long song title that should wrap onto a second line nicely',
          subtitle: 'Artist',
          position: position,
          duration: const Duration(minutes: 3),
          playing: false,
          semitones: semitones,
          speed: speed,
          onPlayPause: () => log.add('play'),
          onSeek: (d) => log.add('seek ${d.inSeconds}'),
          onSemitones: (v) => log.add('pitch $v'),
          onSpeed: (v) => log.add('speed $v'),
          footer: const Text('footer'),
        ),
      ),
    ));
  }

  testWidgets('buttons call back with the right values', (t) async {
    final log = <String>[];
    await pump(t, log: log);
    await t.tap(find.bySemanticsLabel('Increase pitch'));
    await t.tap(find.bySemanticsLabel('Decrease speed'));
    await t.tap(find.bySemanticsLabel('Seek forward 10 seconds'));
    await t.tap(find.bySemanticsLabel('Seek back 10 seconds'));
    await t.tap(find.bySemanticsLabel('Play'));
    expect(log, ['pitch 1', 'speed 0.95', 'seek 40', 'seek 20', 'play']);
    expect(find.text('footer'), findsOneWidget);
  });

  testWidgets('pitch is clamped to +-12 and reset is disabled at defaults',
      (t) async {
    final log = <String>[];
    await pump(t, semitones: 12, log: log);
    await t.tap(find.bySemanticsLabel('Increase pitch'));
    expect(log, ['pitch 12']);
    await t.tap(find.text('Reset').last);
    expect(log, ['pitch 12'], reason: 'speed is at 1.0, reset does nothing');
  });

  testWidgets('seeking back never goes below zero', (t) async {
    final log = <String>[];
    await pump(t, position: const Duration(seconds: 4), log: log);
    await t.tap(find.bySemanticsLabel('Seek back 10 seconds'));
    expect(log, ['seek 0']);
  });
}

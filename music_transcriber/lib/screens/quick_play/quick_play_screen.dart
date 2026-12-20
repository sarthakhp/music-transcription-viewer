import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'quick_play_controller.dart';

/// Opened by sharing a YouTube link to the app: plays it with pitch/speed.
class QuickPlayScreen extends StatefulWidget {
  final String link;
  const QuickPlayScreen({super.key, required this.link});

  @override
  State<QuickPlayScreen> createState() => _QuickPlayScreenState();
}

class _QuickPlayScreenState extends State<QuickPlayScreen> {
  late final QuickPlayController _c = QuickPlayController(widget.link)
    ..addListener(_rebuild);

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _c.removeListener(_rebuild);
    _c.dispose();
    super.dispose();
  }

  void _close() =>
      context.canPop() ? context.pop() : context.go('/');

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
              icon: const Icon(Icons.arrow_back), onPressed: _close),
          title: const Text('Quick play'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: _body(context),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_c.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_c.error != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_c.error!, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: _c.load, child: const Text('Retry')),
        ]),
      );
    }
    final s = _c.stream!;
    return ListView(children: [
      Text(s.title, style: Theme.of(context).textTheme.titleLarge),
      if (s.author != null) Text(s.author!),
      const SizedBox(height: 16),
      _Transport(player: _c.player),
      const Divider(height: 32),
      _Labeled(
        label: 'Pitch: ${_c.semitones > 0 ? '+' : ''}${_c.semitones} semitones',
        onReset: () => _c.setSemitones(0),
        child: Row(children: [
          IconButton(
              onPressed: () => _c.setSemitones(_c.semitones - 1),
              icon: const Icon(Icons.remove)),
          Expanded(
            child: Slider(
              min: -12,
              max: 12,
              divisions: 24,
              value: _c.semitones.toDouble(),
              onChanged: (v) => _c.setSemitones(v.round()),
            ),
          ),
          IconButton(
              onPressed: () => _c.setSemitones(_c.semitones + 1),
              icon: const Icon(Icons.add)),
        ]),
      ),
      _Labeled(
        label: 'Speed: ${_c.speed.toStringAsFixed(2)}x',
        onReset: () => _c.setSpeed(1),
        child: Slider(
          min: 0.5,
          max: 1.5,
          divisions: 20,
          value: _c.speed,
          onChanged: _c.setSpeed,
        ),
      ),
    ]);
  }
}

class _Labeled extends StatelessWidget {
  final String label;
  final VoidCallback onReset;
  final Widget child;
  const _Labeled(
      {required this.label, required this.onReset, required this.child});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(label)),
            TextButton(onPressed: onReset, child: const Text('Reset')),
          ]),
          child,
        ],
      );
}

class _Transport extends StatelessWidget {
  final AudioPlayer player;
  const _Transport({required this.player});

  static String _fmt(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: player.positionStream,
      builder: (context, snap) {
        final pos = snap.data ?? Duration.zero;
        final dur = player.duration ?? Duration.zero;
        final max = dur.inMilliseconds.toDouble();
        return Column(children: [
          Slider(
            max: max > 0 ? max : 1,
            value: pos.inMilliseconds.toDouble().clamp(0, max > 0 ? max : 1),
            onChanged: (v) => player.seek(Duration(milliseconds: v.round())),
          ),
          Row(children: [
            Text(_fmt(pos)),
            const Spacer(),
            StreamBuilder<PlayerState>(
              stream: player.playerStateStream,
              builder: (context, st) {
                final playing = st.data?.playing ?? false;
                return IconButton.filled(
                  iconSize: 36,
                  onPressed: playing ? player.pause : player.play,
                  icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                );
              },
            ),
            const Spacer(),
            Text(_fmt(dur)),
          ]),
        ]);
      },
    );
  }
}

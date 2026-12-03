part of 'home_screen.dart';

// ignore_for_file: invalid_use_of_protected_member

final _digitKeyMap = {
  LogicalKeyboardKey.digit1: 1, LogicalKeyboardKey.numpad1: 1,
  LogicalKeyboardKey.digit2: 2, LogicalKeyboardKey.numpad2: 2,
  LogicalKeyboardKey.digit3: 3, LogicalKeyboardKey.numpad3: 3,
  LogicalKeyboardKey.digit4: 4, LogicalKeyboardKey.numpad4: 4,
  LogicalKeyboardKey.digit5: 5, LogicalKeyboardKey.numpad5: 5,
  LogicalKeyboardKey.digit6: 6, LogicalKeyboardKey.numpad6: 6,
  LogicalKeyboardKey.digit7: 7, LogicalKeyboardKey.numpad7: 7,
  LogicalKeyboardKey.digit8: 8, LogicalKeyboardKey.numpad8: 8,
  LogicalKeyboardKey.digit9: 9, LogicalKeyboardKey.numpad9: 9,
};

extension _HomeScreenViewControls on _HomeScreenState {

  // --- Scroll animation (needs AnimationController from State) --------------

  void _onScrollAnimationUpdate() {
    if (_scrollAnimation != null) {
      _viewState.setViewStartTime(_scrollAnimation!.value);
    }
  }

  void _animateScrollTo(double targetTime) {
    _scrollAnimation = Tween<double>(
      begin: _viewState.viewStartTime,
      end: targetTime,
    ).animate(CurvedAnimation(
      parent: _scrollAnimationController,
      curve: Curves.easeOutCubic,
    ));
    _scrollAnimationController.forward(from: 0);
  }

  // --- Gesture callbacks (passed to PitchGraph) -----------------------------

  void _handleZoom(double zoomDelta, double focalPointRatio) {
    final maxTime = context.read<AppState>().pitchData?.maxTime ?? 120.0;
    _viewState.zoomXAtFocal(zoomDelta, focalPointRatio, maxTime: maxTime);
  }

  void _handleYPan(double scrollDeltaY) {
    _viewState.panY(scrollDeltaY);
  }

  // Roughly matches one mouse-wheel notch, so an arrow-key press moves the
  // view a comparable amount to a single wheel tick over the graph.
  static const double _yPanKeyStep = 60;

  void _handlePan(double panDelta) {
    final maxTime = context.read<AppState>().pitchData?.maxTime ?? 120;
    _viewState.panX(panDelta, maxTime: maxTime);
  }

  // --- OS media controls (notification / lock screen / media keys) ----------

  void _attachMediaSession(AppState appState) {
    _mediaSession.attach(
      title: appState.audioFileName ?? 'Audio',
      onPlay: () {
        if (!_countIn.isRunning && !context.read<AppState>().isPlaying) _togglePlayback();
      },
      onPause: () {
        _countIn.cancel();
        _audioService.pause();
      },
      onSeekTo: _seekTo,
      onSeekBy: (delta) {
        final duration = context.read<AppState>().duration;
        _seekTo((_audioService.position.inMilliseconds / 1000.0 + delta)
            .clamp(0.0, duration > 0 ? duration : double.infinity)
            .toDouble());
      },
      onRestart: () => _seekTo(0),
    );
    _syncMediaSession();
  }

  /// Pushes play state, position, duration and speed to the OS media UI.
  ///
  /// [position] overrides the player's position right after a seek, because
  /// the player reports the old position until the seek has completed.
  void _syncMediaSession({double? position}) {
    final appState = context.read<AppState>();
    _mediaSession.updateState(
      playing: _audioService.isPlaying,
      position: position ?? _audioService.position.inMilliseconds / 1000.0,
      duration: appState.duration,
      speed: _playbackSpeed,
    );
  }

  // --- Seek -----------------------------------------------------------------

  static const double _fastSeekStepSeconds = 5;

  void _seekTo(double time) {
    PerformanceMonitor.instance.reportAction(UserAction.seek);
    _lastTickPosition = time;
    _audioService.seekToSeconds(time);
    _syncMediaSession(position: time);

    final maxTime = context.read<AppState>().pitchData?.maxTime ?? 120;
    final maxStart = max(0.0, maxTime - _viewState.viewWindowSize).toDouble();
    final centeredStart =
        (time - _viewState.viewWindowSize / 2).clamp(0.0, maxStart).toDouble();

    if (_viewState.autoScroll) {
      // Keep playhead centered with auto-scroll. Set immediately (no scroll
      // animation) so continuous follow during playback doesn't fight the tween.
      _scrollAnimationController.stop();
      _viewState.setViewStartTime(centeredStart);
      return;
    }

    // Auto-scroll off: only move the window if the target is off-screen.
    final isOutsideView =
        time < _viewState.viewStartTime || time > _viewState.viewEndTime;
    if (isOutsideView) {
      _animateScrollTo(centeredStart);
    }
  }

  // --- Speed ----------------------------------------------------------------

  static const _speedPresets = [0.1, 0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  void _stepSpeed(int direction) {
    final currentIndex = _speedPresets.indexOf(_playbackSpeed);
    if (currentIndex < 0) return;
    final newIndex = (currentIndex + direction).clamp(0, _speedPresets.length - 1);
    _setSpeed(_speedPresets[newIndex]);
  }

  void _setSpeed(double speed) {
    setState(() => _playbackSpeed = speed);
    _audioService.setSpeed(speed);
    _syncMediaSession();
  }

  // --- Keyboard shortcuts ---------------------------------------------------

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;

    // Don't intercept keys when a text field has focus
    final primaryFocus = FocusManager.instance.primaryFocus;
    if (primaryFocus != null &&
        primaryFocus.context != null &&
        primaryFocus.context!.findAncestorWidgetOfExactType<EditableText>() != null) {
      return KeyEventResult.ignored;
    }

    final appState = context.read<AppState>();
    if (!appState.isReady) return KeyEventResult.ignored;

    final currentTime = appState.currentTime;
    final maxTime = appState.pitchData?.maxTime ?? 120;

    if (event.logicalKey == LogicalKeyboardKey.space) {
      _togglePlayback();
      return KeyEventResult.handled;
    }

    // Enter: back to the start (of the cycle region when cycle is on)
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      _seekTo(_cycle.active ? _cycle.start : 0);
      return KeyEventResult.handled;
    }

    // Cmd+Shift+Up/Down: transpose pitch
    if (HardwareKeyboard.instance.isMetaPressed &&
        HardwareKeyboard.instance.isShiftPressed) {
      if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        if (_transposeAmount < 12) {
          setState(() => _transposeAmount = _transposeAmount + 1);
          _audioService.setPitchSemitones(_transposeAmount);
        }
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        if (_transposeAmount > -12) {
          setState(() => _transposeAmount = _transposeAmount - 1);
          _audioService.setPitchSemitones(_transposeAmount);
        }
        return KeyEventResult.handled;
      }
    }

    // Plain Up/Down: pan the pitch view vertically (Cmd+Shift+Up/Down above
    // takes priority for transpose).
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      _handleYPan(-_yPanKeyStep);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _handleYPan(_yPanKeyStep);
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
        event.logicalKey == LogicalKeyboardKey.arrowRight) {
      final step = HardwareKeyboard.instance.isMetaPressed
          ? _fastSeekStepSeconds
          : AudioControls.seekStepSeconds;
      final direction = event.logicalKey == LogicalKeyboardKey.arrowLeft ? -1 : 1;
      _seekTo((currentTime + direction * step).clamp(0, maxTime));
      return KeyEventResult.handled;
    }

    final isPlus = event.logicalKey == LogicalKeyboardKey.equal ||
        event.logicalKey == LogicalKeyboardKey.add;
    final isMinus = event.logicalKey == LogicalKeyboardKey.minus ||
        event.logicalKey == LogicalKeyboardKey.underscore;
    if (isPlus || isMinus) {
      // Cmd held: let the browser handle page zoom (Cmd+Shift+= / Cmd+-)
      if (HardwareKeyboard.instance.isMetaPressed ||
          HardwareKeyboard.instance.isControlPressed) {
        return KeyEventResult.ignored;
      }
      if (HardwareKeyboard.instance.isShiftPressed) {
        // Shift+/- : horizontal zoom (zoomXAtFocal uses +delta=in, -delta=out)
        _viewState.zoomXAtFocal(isPlus ? 1.0 : -1.0, 0.5, maxTime: maxTime);
      } else {
        // +/- : vertical zoom
        _viewState.zoomY(isPlus ? ViewState.zoomFactor : 1.0 / ViewState.zoomFactor);
      }
      return KeyEventResult.handled;
    }

    // Top-row and numpad 0–9: seek to 0%, 10%, 20%, … 90% of duration (YouTube-style)
    if (event.logicalKey == LogicalKeyboardKey.digit0 ||
        event.logicalKey == LogicalKeyboardKey.numpad0) {
      _seekTo(0);
      return KeyEventResult.handled;
    }
    final digitN = _digitKeyMap[event.logicalKey];
    if (digitN != null) {
      _seekTo(maxTime * digitN / 10);
      return KeyEventResult.handled;
    }

    // A: toggle auto-scroll during playback
    if (event.logicalKey == LogicalKeyboardKey.keyA) {
      final turningOn = !_viewState.autoScroll;
      final appState = context.read<AppState>();
      _viewState.setAutoScroll(
        turningOn,
        snapToTime: turningOn ? appState.currentTime : null,
        maxTime: appState.pitchData?.maxTime,
      );
      return KeyEventResult.handled;
    }

    // Shift+, ("<") / Shift+. (">"): slower / faster, like YouTube.
    if (HardwareKeyboard.instance.isShiftPressed &&
        !HardwareKeyboard.instance.isMetaPressed &&
        !HardwareKeyboard.instance.isControlPressed) {
      if (event.logicalKey == LogicalKeyboardKey.comma ||
          event.logicalKey == LogicalKeyboardKey.less) {
        _stepSpeed(-1);
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.period ||
          event.logicalKey == LogicalKeyboardKey.greater) {
        _stepSpeed(1);
        return KeyEventResult.handled;
      }
    }
    if (event.logicalKey == LogicalKeyboardKey.backslash) {
      _setSpeed(1.0);
      return KeyEventResult.handled;
    }

    // C: cycle on/off. K: count-in on/off. I / O: cycle start / end at playhead.
    final plainKey = !HardwareKeyboard.instance.isMetaPressed &&
        !HardwareKeyboard.instance.isControlPressed;
    if (plainKey && event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.keyC) {
        _toggleCycle();
        return KeyEventResult.handled;
      }
      final shift = HardwareKeyboard.instance.isShiftPressed;
      final key = event.logicalKey;
      // S: Sargam / Western notation
      if (key == LogicalKeyboardKey.keyS && !shift) {
        setState(() => _sargamEnabled = !_sargamEnabled);
        _userSettings.saveSargamEnabled(_sargamEnabled);
        _saveCurrentJobSettings();
        return KeyEventResult.handled;
      }
      // V / B / N: show or hide the Vocals / Bass / Other layers
      if (key == LogicalKeyboardKey.keyV) {
        setState(() => _showVocals = !_showVocals);
        _debouncedSaveJobSettings();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyB) {
        setState(() => _showBass = !_showBass);
        _debouncedSaveJobSettings();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyN) {
        setState(() => _showOther = !_showOther);
        _debouncedSaveJobSettings();
        return KeyEventResult.handled;
      }
      // J / L: back / forward 5s (YouTube style). Home / End: start / end.
      if (key == LogicalKeyboardKey.keyJ || key == LogicalKeyboardKey.keyL) {
        final dir = key == LogicalKeyboardKey.keyJ ? -1 : 1;
        _seekTo((currentTime + dir * 5).clamp(0, maxTime));
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.home) {
        _seekTo(_cycle.active ? _cycle.start : 0);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.end) {
        _seekTo(_cycle.active ? _cycle.end : maxTime);
        return KeyEventResult.handled;
      }
      // R: reset zoom
      if (key == LogicalKeyboardKey.keyR) {
        _viewState.resetZoom();
        return KeyEventResult.handled;
      }
      // G: jump to the start of the cycle region (if any)
      if (key == LogicalKeyboardKey.keyG && _cycle.hasRegion) {
        _seekTo(_cycle.start);
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.keyK) {
        _toggleCountIn();
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.keyI) {
        _setCycleEdge(start: true);
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.keyO) {
        _setCycleEdge(start: false);
        return KeyEventResult.handled;
      }
    }

    if (event.logicalKey == LogicalKeyboardKey.keyT) {
      if (_tanpura.isPlaying) {
        _tanpura.stop();
      } else {
        _tanpura.setSemitones(_scaleRoot);
        _tanpura.start();
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }
}

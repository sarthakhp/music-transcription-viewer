import 'dart:async';
import 'dart:convert' show jsonEncode;
import 'dart:math' show max;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../providers/theme_provider.dart';
import '../services/audio_service.dart';
import '../services/audio_stems.dart';
import '../services/transcription_api_service.dart';
import '../models/cycle_state.dart';
import '../services/count_in_service.dart';
import '../services/settings_sync_service.dart';
import '../services/upload_service.dart';
import '../services/job_polling_service.dart';
import '../services/user_settings.dart';
import '../config/api_config.dart';
import '../utils/music_utils.dart';
import '../utils/responsive.dart';
import '../utils/performance_monitor.dart';
import '../utils/download_helper.dart';
import '../services/audio_export_service.dart';
import '../models/view_state.dart';
import '../widgets/graph_constants.dart';
import '../widgets/graph_overlay_controls.dart';
import '../widgets/pitch_graph.dart';
import '../widgets/audio_controls.dart';
import '../models/audio_content_type.dart';
import '../models/job_settings.dart';
import '../models/job.dart';
import 'widgets/loading_overlay.dart';
import 'widgets/keyboard_shortcuts_dialog.dart';
import 'widgets/upload_layout.dart';
import 'widgets/reprocess_sheet.dart';
import '../services/cloud_upload/upload_queue.dart';
import '../utils/friendly_error.dart';
import 'widgets/phone_viewer_app_bar.dart';
import 'widgets/viewer_toolbar.dart';
import 'widgets/count_in_control.dart';
import 'widgets/cycle_button.dart';
import 'widgets/tanpura_control.dart';
import '../services/tanpura_service.dart';
import '../services/media_session/media_session.dart';
import '../services/library_sync.dart';
import 'package:go_router/go_router.dart';
import '../services/export_notifier.dart';
import 'widgets/export_progress_banner.dart';
import 'widgets/home_top_bar.dart';

part 'home_screen_audio.dart';
part 'home_screen_count_in.dart';
part 'home_screen_cycle.dart';
part 'home_screen_jobs.dart';
part 'home_screen_view_controls.dart';

/// Main home screen of the Music Transcriber app
class HomeScreen extends StatefulWidget {
  final String? initialJobId;

  const HomeScreen({super.key, this.initialJobId});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final bool _isLoadingJson = false;
  bool _isLoadingAudio = false; // Show loading indicator while audio files are being prepared
  String? _loadingAudioStatus; // Detailed loading status message

  // Audio service
  final AudioService _audioService = AudioService();
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration?>? _durationSubscription;
  StreamSubscription<bool>? _playingSubscription;
  StreamSubscription<AudioPlayerState>? _processingStateSubscription;
  bool _audioLoaded = false;
  String? _preparingAudioForJobId; // guards _prepareAudioForJob against re-entry, per job
  bool _waitingForBuffer = false; // true while audio is mid-buffer stall

  // Tanpura drone synthesizer
  final TanpuraService _tanpura = TanpuraService();
  final CountInService _countIn = CountInService();
  final CycleState _cycle = CycleState();
  int _lastCountInBeats = 4;
  double? _pendingRestorePosition; // playhead to resume at once audio is ready
  Timer? _positionSaveTimer;
  double _lastTickPosition = 0; // for detecting the playhead reaching the cycle end

  // Download export state
  bool _isExporting = false;
  double _exportProgress = 0.0;
  String? _exportingStem;

  // Playhead driven by a vsync Ticker that reads media.currentTime directly
  // each frame — no dead-reckoning, no correction jumps.
  Ticker? _playheadTicker;

  // Persisted user settings
  final UserSettings _userSettings = UserSettings();
  final SettingsSyncService _settingsSync = SettingsSyncService();

  // API services
  late final TranscriptionApiService _apiService;
  late final UploadService _uploadService;
  late final JobPollingService _pollingService;

  // Job list state
  List<JobListItem> _completedJobs = [];
  List<JobListItem> _failedJobs = [];
  bool _isLoadingJobs = false;

  /// Jobs published to cloud storage, from the last successful cloud listing.
  /// Empty (and badges hidden) when the cloud isn't configured or reachable.
  List<JobListItem> _cloudJobs = [];
  bool _cloudAvailable = false;

  // Audio track switching
  AudioTrackType _currentTrack = AudioTrackType.original;
  bool _isSwitchingTrack = false;

  // Layer visibility toggles for the pitch graph
  bool _showVocals = true;
  bool _showBass = true;
  bool _showOther = true;

  // Minimum confidence thresholds for each layer (0.0 = show all)
  double _vocalsMinConfidence = 0.0;
  double _bassMinConfidence = 0.0;
  double _otherMinConfidence = 0.0;

  // Playback speed (preset steps: 0.5, 0.75, 1.0, 1.25, 1.5, 2.0)
  double _playbackSpeed = 1.0;

  // Transpose: semitones offset applied to visual display AND audio pitch shift
  int _transposeAmount = 0;

  // Sargam notation display
  bool _sargamEnabled = false;
  int _scaleRoot = 0; // 0=C, 1=C#, 2=D, ... 11=B

  // Vocal detail (frames per second for pitch display)
  int _vocalDetail = 10;

  // View state (pan, zoom, auto-scroll) — isolated from main widget tree
  final ViewState _viewState = ViewState();

  // Smooth scrolling animation (needs TickerProvider, so stays here)
  late AnimationController _scrollAnimationController;
  Animation<double>? _scrollAnimation;

  // Keyboard focus
  final FocusNode _focusNode = FocusNode();

  // Per-job settings auto-save debouncing
  Timer? _saveSettingsTimer;

  /// The per-song settings last applied or saved for the open song. Used to
  /// tell real edits from passive saves (e.g. the playhead moving).
  JobSettings? _lastSavedSettings;

  /// OS media UI (notification / lock screen / media keys) on web.
  final MediaSessionController _mediaSession = MediaSessionController();
  String? _currentJobId;
  late final LibrarySync _librarySync;

  @override
  void initState() {
    super.initState();

    // Listen to ViewState changes to auto-save zoom/pan
    _viewState.addListener(_onViewStateChanged);
    _cycle.addListener(_debouncedSaveJobSettings);

    PerformanceMonitor.instance.start();

    // Initialize smooth scroll animation controller
    _scrollAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scrollAnimationController.addListener(_onScrollAnimationUpdate);

    // Initialize API services
    final appState = context.read<AppState>();
    _apiService = TranscriptionApiService();
    _librarySync = LibrarySync(_apiService, reload: _loadCompletedJobs)..start();
    _uploadService = UploadService(
      apiService: _apiService,
      appState: appState,
    );
    _pollingService = JobPollingService(
      apiService: _apiService,
      appState: appState,
      prepareAudio: _prepareAudioForJob,
    );

    // Load persisted user settings, then apply to state
    _userSettings.load().then((_) {
      if (!mounted) return;
      setState(() {
        _playbackSpeed = _userSettings.playbackSpeed;
        _transposeAmount = _userSettings.transposeAmount;
        _scaleRoot = _userSettings.scaleRoot;
        _tanpura.setSemitones(_userSettings.scaleRoot);
        _sargamEnabled = _userSettings.sargamEnabled;
        _vocalDetail = _userSettings.vocalDetail;
      });
      _countIn.setBeats(_userSettings.countInBeats);
      final appState = context.read<AppState>();
      appState.setReferenceFrequency(_userSettings.referenceFrequency);

      // Apply saved theme mode
      final themeProvider = context.read<ThemeProvider>();
      themeProvider.setThemeMode(_userSettings.themeMode);

      // Only auto-open a job when the URL explicitly points at one.
      // Visiting the plain root always shows the home/library screen.
      if (widget.initialJobId != null) {
        _restoreLastJob(widget.initialJobId!);
      }
    });

    // Load completed jobs after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCompletedJobs();
    });
  }

  /// true = cycle region only, false = whole track, null = cancelled.
  Future<bool?> _askExportScope() {
    final len = (_cycle.end - _cycle.start).toStringAsFixed(1);
    return showDialog<bool>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Export which part?'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Cycle region only (${len}s)'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Whole track'),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadStem(String stemLabel, Uint8List sourceBytes) async {
    if (_isExporting) return;
    double? regionStart;
    double? regionEnd;
    if (_cycle.hasRegion) {
      final regionOnly = await _askExportScope();
      if (regionOnly == null || !mounted) return;
      if (regionOnly) {
        regionStart = _cycle.start;
        regionEnd = _cycle.end;
      }
    }
    setState(() {
      _isExporting = true;
      _exportProgress = 0;
      _exportingStem = stemLabel;
    });
    try {
      final appState = context.read<AppState>();
      final baseName = (appState.audioFileName ?? stemLabel)
          .replaceAll(RegExp(r'\.[^.]+$'), ''); // strip extension
      final suffix = StringBuffer(stemLabel == 'original' ? '' : '_$stemLabel');
      if (_transposeAmount != 0) {
        suffix.write(_transposeAmount > 0 ? '_+${_transposeAmount}st' : '_${_transposeAmount}st');
      }
      if (_playbackSpeed != 1.0) {
        suffix.write('_${_playbackSpeed}x');
      }
      if (regionStart != null) suffix.write('_region');
      final filename = '$baseName$suffix.mp3';

      final mp3Bytes = await AudioExportService.exportMp3(
        sourceBytes,
        semitones: _transposeAmount,
        speed: _playbackSpeed,
        onProgress: (p) {
          if (mounted) setState(() => _exportProgress = p);
          ExportNotifier.progress('Exporting ${stemLabel}', p);
        },
        startSeconds: regionStart,
        endSeconds: regionEnd,
      );
      downloadBytes(mp3Bytes, filename, 'audio/mpeg');
      ExportNotifier.finished('$stemLabel exported');
    } catch (e) {
      ExportNotifier.finished('$stemLabel export', failed: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() { _isExporting = false; _exportingStem = null; });
    }
  }

  @override
  void dispose() {
    _librarySync.dispose();
    _positionSaveTimer?.cancel();
    _saveSettingsTimer?.cancel();
    _settingsSync.flush();
    _settingsSync.dispose();
    _viewState.removeListener(_onViewStateChanged);
    _stopPlayheadAnimation();
    _scrollAnimationController.removeListener(_onScrollAnimationUpdate);
    _scrollAnimationController.dispose();
    _viewState.dispose();
    _focusNode.dispose();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _playingSubscription?.cancel();
    _processingStateSubscription?.cancel();
    _mediaSession.detach();
    _audioService.dispose();
    _tanpura.dispose();
    _countIn.dispose();
    _cycle.dispose();

    PerformanceMonitor.instance.stop();
    _pollingService.dispose();
    _apiService.dispose();

    super.dispose();
  }

  // --- Per-job settings auto-save ------------------------------------------

  void _onViewStateChanged() {
    _debouncedSaveJobSettings();
  }

  void _debouncedSaveJobSettings() {
    _saveSettingsTimer?.cancel();
    _saveSettingsTimer = Timer(const Duration(milliseconds: 500), () {
      _saveCurrentJobSettings();
    });
  }

  /// The settings as the UI currently shows them (without a timestamp).
  JobSettings _currentSettingsSnapshot() {
    return _viewState
        .extractViewSettings(
          playbackSpeed: _playbackSpeed,
          transposeAmount: _transposeAmount,
          sargamEnabled: _sargamEnabled,
          scaleRoot: _scaleRoot,
        )
        .copyWith(
          showVocals: _showVocals,
          showBass: _showBass,
          showOther: _showOther,
          vocalsMinConfidence: _vocalsMinConfidence,
          bassMinConfidence: _bassMinConfidence,
          otherMinConfidence: _otherMinConfidence,
          vocalDetail: _vocalDetail,
          referenceFrequency: context.read<AppState>().referenceFrequency,
          track: _currentTrack.name,
          bpmOverride: context.read<AppState>().bpmOverride ?? 0,
          cycleEnabled: _cycle.enabled,
          cycleStart: _cycle.start,
          cycleEnd: _cycle.end,
          positionSeconds: context.read<AppState>().currentTime,
        );
  }

  /// Treat what the UI shows right now as the already-saved state, with the
  /// given timestamp. Called after restoring a song's settings so that the
  /// restore itself doesn't look like a user edit.
  void _rebaselineSettings(int updatedAtMs) {
    _lastSavedSettings = _currentSettingsSnapshot().copyWith(updatedAtMs: updatedAtMs);
  }

  void _saveCurrentJobSettings() {
    final jobId = _currentJobId;
    if (jobId == null) return;

    final current = _currentSettingsSnapshot();

    // Only a real change gets a new timestamp and goes to the cloud. Passive
    // saves (the view following the playhead) are kept locally and ride along
    // with the next real change, so merely opening a song never overwrites
    // newer settings from another device.
    final previous = _lastSavedSettings;
    final edited = previous == null || _differsIgnoringPlayhead(previous, current);
    final settings = current.copyWith(
      updatedAtMs: edited
          ? DateTime.now().millisecondsSinceEpoch
          : previous.updatedAtMs,
    );
    _lastSavedSettings = settings;
    _userSettings.saveJobSettings(jobId, settings);
    if (edited) _settingsSync.schedulePush(jobId, settings);
  }

  /// Whether two settings differ in anything but the scroll position and
  /// timestamp.
  bool _differsIgnoringPlayhead(JobSettings a, JobSettings b) {
    Map<String, dynamic> comparable(JobSettings s) => s.toJson()
      ..remove('viewStartTime')
      ..remove('positionSeconds')
      ..remove('updatedAtMs');
    return jsonEncode(comparable(a)) != jsonEncode(comparable(b));
  }

  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The route keeps this State alive across /jobs/:id changes (see
    // router.dart), so browser back/forward arrives here instead of initState.
    final id = widget.initialJobId;
    if (id == oldWidget.initialJobId || id == _currentJobId) return;
    final appState = context.read<AppState>();
    if (id == null) {
      if (appState.isReady) _resetViewer(goHome: false);
    } else {
      if (appState.isReady) _resetViewer(goHome: false);
      _onJobSelected(id);
    }
  }

  /// Tear the open song down and return to the library. [goHome] also
  /// updates the URL; browser back sets it already, so it passes false.
  void _resetViewer({required bool goHome}) {
    // Save first: the playhead, view and cycle are cleared below.
    _saveCurrentJobSettings();
    _stopPlayheadAnimation();
    _mediaSession.detach();
    _audioService.stop();
    _audioLoaded = false;
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _playingSubscription?.cancel();
    _processingStateSubscription?.cancel();
    _countIn.cancel();
    _cycle.clear();
    _saveSettingsTimer?.cancel();
    _settingsSync.flush();
    _lastSavedSettings = null;
    _viewState.resetZoom();
    context.read<AppState>().reset();
    _currentJobId = null;

    if (goHome) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Only rebuild the outer shell when ready/loading state changes — NOT on
    // every currentTime tick. Fast-changing fields (currentTime, isPlaying,
    // duration) are consumed via Consumer/Selector inside specific widgets.
    return Selector<AppState, ({bool isReady, bool isLoading, bool isPreparingAudio, bool isJobFailed})>(
      selector: (_, s) => (isReady: s.isReady, isLoading: s.isLoading, isPreparingAudio: s.isPreparingAudio, isJobFailed: s.isJobFailed),
      builder: (context, shell, _) {
        final appState = context.read<AppState>();
        final isNarrowAppBar = MediaQuery.sizeOf(context).width < 480;
        final layout = ViewerLayout.of(context);
        final isPhoneViewer = shell.isReady && layout.isPhone;

        void handleLoadNew() => _resetViewer(goHome: true);

        // Phone back button inside a song returns to the library instead of
        // quitting the app (the router replaces `/` with `/jobs/:id`).
        return PopScope(
          canPop: !(shell.isReady || shell.isPreparingAudio),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) handleLoadNew();
          },
          child: Focus(
          focusNode: _focusNode,
          onKeyEvent: _handleKeyEvent,
          autofocus: true,
          child: GestureDetector(
            onTap: () => _focusNode.requestFocus(),
            child: Scaffold(
              appBar: !shell.isReady
                  ? null
                  : isPhoneViewer
                  ? PhoneViewerAppBar(
                      appState: appState,
                      compactHeight: layout == ViewerLayout.phoneLandscape,
                      inlineControls: layout == ViewerLayout.phoneLandscape
                          ? _buildViewerToolbar(appState,
                              isNarrow: true, isPhone: true, inline: true)
                          : null,
                      tanpuraButton: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CycleButton(cycle: _cycle, onPressed: _toggleCycle),
                          CountInButton(countIn: _countIn, onBeatsChanged: _setCountInBeats),
                          TanpuraButton(
                            tanpura: _tanpura,
                            onBeforeStart: () => _tanpura.setSemitones(_scaleRoot),
                          ),
                        ],
                      ),
                      onBpmChanged: _setBpm,
                      onBack: handleLoadNew,
                      onRename: (newName) {
                        appState.renameAudioFile(newName);
                        _mediaSession.updateMetadata(newName);
                        final jobId = _currentJobId;
                        if (jobId != null) _apiService.renameJob(jobId, newName);
                      },
                      isExporting: _isExporting,
                      exportProgress: _exportProgress,
                      onDownload: _downloadStem,
                      onThemeToggle: () {
                        final themeProvider = context.read<ThemeProvider>();
                        themeProvider.cycleThemeMode();
                        _userSettings.saveThemeMode(themeProvider.themeMode);
                      },
                    )
                  : AppBar(
                title: InkWell(
                  onTap: shell.isReady ? handleLoadNew : null,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.graphic_eq_rounded, color: colorScheme.primary),
                        const SizedBox(width: 12),
                        // Flexible + ellipsis instead of a bare Text: without this
                        // the title Row overflows once the actions squeeze its
                        // space on narrow screens (RenderFlex overflow banner).
                        const Flexible(
                          child: Text(
                            'Music Transcriber',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  // Theme toggle button (always visible)
                  Consumer<ThemeProvider>(
                    builder: (context, themeProvider, _) => IconButton(
                      icon: Icon(themeProvider.themeModeIcon),
                      onPressed: () {
                        themeProvider.cycleThemeMode();
                        _userSettings.saveThemeMode(themeProvider.themeMode);
                      },
                      tooltip: themeProvider.themeModeTooltip,
                    ),
                  ),
                  if (shell.isReady) CycleButton(cycle: _cycle, onPressed: _toggleCycle),
                  if (shell.isReady)
                    CountInButton(countIn: _countIn, onBeatsChanged: _setCountInBeats),
                  if (shell.isReady)
                    TanpuraButton(
                      tanpura: _tanpura,
                      onBeforeStart: () => _tanpura.setSemitones(_scaleRoot),
                    ),
                  if (shell.isReady)
                    _DownloadMenuButton(
                      appState: appState,
                      isExporting: _isExporting,
                      exportProgress: _exportProgress,
                      exportingStem: _exportingStem,
                      onDownload: _downloadStem,
                    ),
                  // Hidden on narrow screens — a keyboard-shortcuts dialog
                  // isn't relevant without a physical keyboard, and it just
                  // steals space that "Load New" needs.
                  if (shell.isReady && !isNarrowAppBar)
                    IconButton(
                      icon: const Icon(Icons.keyboard_rounded),
                      onPressed: () => KeyboardShortcutsDialog.show(context),
                      tooltip: 'Keyboard shortcuts',
                    ),
                  if (shell.isReady)
                    isNarrowAppBar
                        ? IconButton(
                            icon: const Icon(Icons.refresh_rounded),
                            onPressed: handleLoadNew,
                            tooltip: 'Load New',
                          )
                        : TextButton.icon(
                            onPressed: handleLoadNew,
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Load New'),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                  const SizedBox(width: 8),
                ],
              ),
              body: Stack(
                children: [
                  if (shell.isReady)
                    SafeArea(child: _buildViewerLayout(context, appState))
                  else ...[
                    SafeArea(
                        top: false,
                        child: _buildUploadLayout(context, appState)),
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: SafeArea(
                        bottom: false,
                        child: HomeTopBar(onCycleTheme: () {
                          final themeProvider = context.read<ThemeProvider>();
                          themeProvider.cycleThemeMode();
                          _userSettings.saveThemeMode(themeProvider.themeMode);
                        }),
                      ),
                    ),
                  ],
                  if (_isExporting)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: SafeArea(
                        child: ExportProgressBanner(
                          label: _exportingStem ?? 'audio',
                          progress: _exportProgress,
                        ),
                      ),
                    ),
                  LoadingOverlay(
                    isVisible: (shell.isLoading && !shell.isReady) || shell.isPreparingAudio,
                    message: shell.isPreparingAudio ? 'Preparing audio files...' : null,
                  ),
                ],
              ),
            ),
          ),
          ),
        );
      },
    );
  }

  Widget _buildUploadLayout(BuildContext context, AppState appState) {
    return UploadLayout(
      appState: appState,
      apiService: _apiService,
      completedJobs: _completedJobs,
      failedJobs: _failedJobs,
      isLoadingJobs: _isLoadingJobs,
      onJobSelected: _onJobSelected,
      onJobDeleted: _onJobDeleted,
      onJobRetry: _onJobRetry,
      onReprocess: _onReprocess,
      onFileUpload: _uploadAudioBytes,
      onUrlSubmitted: _submitUrlForTranscription,
      onCancel: _cancelCurrentJob,
      isLoadingJson: _isLoadingJson,
      isLoadingAudio: _isLoadingAudio,
      loadingAudioStatus: _loadingAudioStatus,
      isRemote: ApiConfig.isRemote,
      onLibraryChanged: () => _loadCompletedJobs(fresh: true),
    );
  }

  ViewerToolbar _buildViewerToolbar(
    AppState appState, {
    required bool isNarrow,
    required bool isPhone,
    bool inline = false,
  }) {
    return ViewerToolbar(
          appState: appState,
          audioService: _audioService,
          currentTrack: _currentTrack,
          isSwitchingTrack: _isSwitchingTrack,
          onTrackChanged: _switchTrack,
          isNarrow: isNarrow,
          isPhone: isPhone,
          inline: inline,
          showVocals: _showVocals,
          showBass: _showBass,
          showOther: _showOther,
          onVocalsToggled: (v) {
            setState(() => _showVocals = v);
            _debouncedSaveJobSettings();
          },
          onBassToggled: (v) {
            setState(() => _showBass = v);
            _debouncedSaveJobSettings();
          },
          onOtherToggled: (v) {
            setState(() => _showOther = v);
            _debouncedSaveJobSettings();
          },
          vocalsMinConfidence: _vocalsMinConfidence,
          bassMinConfidence: _bassMinConfidence,
          otherMinConfidence: _otherMinConfidence,
          onVocalsConfidenceChanged: (v) {
            setState(() => _vocalsMinConfidence = v);
            _debouncedSaveJobSettings();
          },
          onBassConfidenceChanged: (v) {
            setState(() => _bassMinConfidence = v);
            _debouncedSaveJobSettings();
          },
          onOtherConfidenceChanged: (v) {
            setState(() => _otherMinConfidence = v);
            _debouncedSaveJobSettings();
          },
          vocalDetail: _vocalDetail,
          onVocalDetailChanged: (v) {
            setState(() => _vocalDetail = v);
            _userSettings.saveVocalDetail(v);
            _debouncedSaveJobSettings();
          },
          onBpmChanged: _setBpm,
          currentJobId: _currentJobId,
          onJobRenamed: (jobId, newName) async {
            await _apiService.renameJob(jobId, newName);
          },
        );
  }

  Widget _buildViewerLayout(BuildContext context, AppState appState) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isNarrow = screenWidth < 800;
    final layout = ViewerLayout.of(context);
    final isPhone = layout.isPhone;

    return Column(
      children: [
        // Top bar with metadata summary and view controls. On a landscape
        // phone the controls move into the app bar to save height.
        if (layout != ViewerLayout.phoneLandscape)
          _buildViewerToolbar(appState, isNarrow: isNarrow, isPhone: isPhone),

        // Main content area — during pan/zoom, only the CustomPaint repaints
        // via ViewState's repaint listenable. No widget rebuild at all.
        Expanded(
          child: ClipRect(
            child: Stack(
              children: [
                RepaintBoundary(
                  child: Selector<AppState, double>(
                    selector: (_, s) => s.currentTime,
                    builder: (context, currentTime, _) {
                      if (appState.pitchData == null) return const SizedBox.shrink();
                      // Update base MIDI range (only changes when data/transpose changes)
                      // Uniform ±3 semitone margin from the most extreme note so the
                      // user can't scroll into empty space beyond actual content.
                      const double yMarginSemitones = 3.0;
                      final pitchData = appState.pitchData!;
                      // Voice-only jobs carry no accompaniment analysis.
                      final chordData = appState.hasAccompanimentAnalysis ? appState.chordData : null;
                      final instrData = appState.hasAccompanimentAnalysis ? appState.instrumentData : null;
                      // Music-only jobs have no voiced frames, so the vocal
                      // range is meaningless; start from a neutral span and
                      // let the instrument notes widen it.
                      final hasVoiced = appState.hasVocalAnalysis && pitchData.voicedFrames.isNotEmpty;
                      double baseMin = 48 - yMarginSemitones;
                      double baseMax = 72 + yMarginSemitones;
                      if (hasVoiced) {
                        final range = pitchData.frequencyRange;
                        baseMin = frequencyToMidi(range.$1, referenceFrequency: appState.referenceFrequency).floor() - yMarginSemitones;
                        baseMax = frequencyToMidi(range.$2, referenceFrequency: appState.referenceFrequency).ceil() + yMarginSemitones;
                      }
                      if (instrData != null) {
                        final (instrMin, instrMax) = instrData.midiRange;
                        if (!hasVoiced) {
                          baseMin = instrMin - yMarginSemitones;
                          baseMax = instrMax + yMarginSemitones;
                        } else {
                          if (instrMin - yMarginSemitones < baseMin) baseMin = instrMin - yMarginSemitones;
                          if (instrMax + yMarginSemitones > baseMax) baseMax = instrMax + yMarginSemitones;
                        }
                      }
                      _viewState.setBaseMidiRange(baseMin + _transposeAmount, baseMax + _transposeAmount);

                      return PitchGraph(
                        viewState: _viewState,
                        data: pitchData,
                        chordData: chordData,
                        instrumentData: instrData,
                        currentTime: currentTime,
                        referenceFrequency: appState.referenceFrequency,
                        showVocals: _showVocals && appState.hasVocalAnalysis,
                        showBass: _showBass,
                        showOther: _showOther,
                        vocalsMinConfidence: _vocalsMinConfidence,
                        bassMinConfidence: _bassMinConfidence,
                        otherMinConfidence: _otherMinConfidence,
                        transposeAmount: _transposeAmount,
                        sargamEnabled: _sargamEnabled,
                        scaleRoot: _scaleRoot,
                        vocalDetail: _vocalDetail,
                        onSeek: _seekTo,
                        onZoom: _handleZoom,
                        onYPan: _handleYPan,
                        onPan: _handlePan,
                        cycle: _cycle,
                      );
                    },
                  ),
                ),

                Positioned.fill(child: CountInOverlay(countIn: _countIn)),

                Positioned(
                  // Sit above the time-axis labels.
                  bottom: (isPhone ? GraphInsets.compact.bottom : GraphInsets.regular.bottom) + 8,
                  right: isPhone ? 12 : 8,
                  child: GraphOverlayControls(
                    viewState: _viewState,
                    touchFriendly: isPhone,
                    currentTime: () => context.read<AppState>().currentTime,
                    maxTime: () => context.read<AppState>().pitchData?.maxTime,
                  ),
                ),
              ],
            ),
          ),
        ),

        // AudioControls — rebuilds on currentTime/isPlaying/duration (Selector)
        // and on viewWindowSize (ListenableBuilder).
        Selector<AppState, ({double currentTime, bool isPlaying, double duration, double referenceFrequency})>(
          selector: (_, s) => (
            currentTime: s.currentTime,
            isPlaying: s.isPlaying,
            duration: s.duration,
            referenceFrequency: s.referenceFrequency,
          ),
          builder: (context, audio, _) => ListenableBuilder(
            listenable: _viewState,
            builder: (context, _) => AudioControls(
              isPlaying: audio.isPlaying,
              currentTime: audio.currentTime,
              duration: audio.duration > 0 ? audio.duration : (appState.pitchData?.maxTime ?? 0.0),
              referenceFrequency: audio.referenceFrequency,
              onPlayPause: _togglePlayback,
              onStop: () => _audioService.stop(),
              onSeek: _seekTo,
              onReferenceFrequencyChange: (frequency) {
                appState.setReferenceFrequency(frequency);
                _userSettings.saveReferenceFrequency(frequency);
                _debouncedSaveJobSettings();
              },
              viewState: _viewState,
              onZoomIn: () => _viewState.zoomY(ViewState.zoomFactor),
              onZoomOut: () => _viewState.zoomY(1.0 / ViewState.zoomFactor),
              viewWindowSize: _viewState.viewWindowSize,
              playbackSpeed: _playbackSpeed,
              onSpeedChanged: (speed) {
                setState(() => _playbackSpeed = speed);
                _audioService.setSpeed(speed);
                _syncMediaSession();
                _userSettings.savePlaybackSpeed(speed);
                _saveCurrentJobSettings();
              },
              transposeAmount: _transposeAmount,
              onTransposeChanged: (n) {
                setState(() => _transposeAmount = n);
                _audioService.setPitchSemitones(n);
                _tanpura.setSemitones(_scaleRoot);
                _userSettings.saveTransposeAmount(n);
                _saveCurrentJobSettings();
              },
              sargamEnabled: _sargamEnabled,
              onSargamToggled: (v) {
                setState(() => _sargamEnabled = v);
                _userSettings.saveSargamEnabled(v);
                _saveCurrentJobSettings();
              },
              scaleRoot: _scaleRoot,
              onScaleRootChanged: (v) {
                setState(() => _scaleRoot = v);
                _userSettings.saveScaleRoot(v);
                _saveCurrentJobSettings();
                _tanpura.setSemitones(v);
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _DownloadMenuButton extends StatelessWidget {
  final AppState appState;
  final bool isExporting;
  final double exportProgress;
  final String? exportingStem;
  final Future<void> Function(String stemLabel, Uint8List bytes) onDownload;

  const _DownloadMenuButton({
    required this.appState,
    required this.isExporting,
    required this.exportProgress,
    required this.exportingStem,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    final stems = <(String, String, Uint8List?)>[
      ('original', 'Original', appState.originalAudio),
      ('vocals', 'Vocals', appState.vocalsAudio),
      ('instrumental', 'Instrumental', appState.instrumentalAudio),
    ].where((s) => s.$3 != null).toList();

    if (stems.isEmpty) return const SizedBox.shrink();

    if (isExporting) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                value: exportProgress > 0 ? exportProgress : null,
                strokeWidth: 2,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              exportingStem != null
                  ? '${(exportProgress * 100).round()}%'
                  : 'Exporting…',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      );
    }

    // Single stem available — just an icon button.
    if (stems.length == 1) {
      final stem = stems.first;
      return IconButton(
        icon: const Icon(Icons.download_rounded),
        tooltip: 'Download ${stem.$2}',
        onPressed: () => onDownload(stem.$1, stem.$3!),
      );
    }

    // Multiple stems — dropdown menu.
    return MenuAnchor(
      builder: (context, controller, _) => IconButton(
        icon: const Icon(Icons.download_rounded),
        tooltip: 'Download audio',
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
      menuChildren: stems.map((stem) {
        return MenuItemButton(
          leadingIcon: const Icon(Icons.audio_file_rounded, size: 18),
          onPressed: () => onDownload(stem.$1, stem.$3!),
          child: Text(stem.$2),
        );
      }).toList(),
    );
  }
}

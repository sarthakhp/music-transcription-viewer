import '../utils/stage_clock.dart';
import 'package:flutter/foundation.dart';
import '../models/audio_content_type.dart';
import '../models/pitch_data.dart';
import '../models/chord_data.dart';
import '../models/instrument_data.dart';
import '../models/job_status.dart';

/// Main application state provider
class AppState extends ChangeNotifier {
  // Data state
  ProcessedFramesData? _pitchData;
  ChordData? _chordData;
  AudioContentType _audioType = AudioContentType.mixed;
  Uint8List? _audioBytes;
  String? _audioFileName;

  // Audio stems (NEW - for API data)
  Uint8List? _originalAudio;
  Uint8List? _vocalsAudio;
  Uint8List? _instrumentalAudio;

  // Instrument transcription data
  InstrumentData? _instrumentData;

  // Playback state
  bool _isPlaying = false;
  double _currentTime = 0;
  double _duration = 0;

  // Display state
  double? _bpmOverride;
  double _referenceFrequency = 440.0; // A4 reference frequency in Hz

  // Job state (NEW)
  String? _currentJobId;
  JobStatus? _jobStatus;
  ProcessingStage? _processingStage;
  int _processingProgress = 0;
  int _stageProgress = 0;
  StageClock? _stageClock;
  double? _cpuPercent;
  String? _processingMessage;
  bool _isUploading = false;
  bool _isProcessing = false;

  // Error and loading state
  String? _errorMessage;
  bool _isLoading = false;
  bool _isPreparingAudio = false; // True while encoding audio files for playback

  // Getters - Data
  ProcessedFramesData? get pitchData => _pitchData;
  ChordData? get chordData => _chordData;

  /// What the loaded job's audio contains (decides which player UI applies).
  AudioContentType get audioType => _audioType;

  /// Voice-only jobs have no accompaniment, so no chords or instrument notes.
  bool get hasAccompanimentAnalysis => _audioType != AudioContentType.vocals;

  /// Music-only jobs have no vocal pitch line.
  bool get hasVocalAnalysis => _audioType != AudioContentType.instrumental;

  void setAudioType(AudioContentType type) {
    if (_audioType == type) return;
    _audioType = type;
    notifyListeners();
  }
  Uint8List? get audioBytes => _audioBytes;
  String? get audioFileName => _audioFileName;

  // Getters - Audio stems (NEW)
  Uint8List? get originalAudio => _originalAudio;
  Uint8List? get vocalsAudio => _vocalsAudio;
  Uint8List? get instrumentalAudio => _instrumentalAudio;

  // Getters - Instrument transcription
  InstrumentData? get instrumentData => _instrumentData;

  // Getters - Playback
  bool get isPlaying => _isPlaying;
  double get currentTime => _currentTime;
  double get duration => _duration;

  // Getters - Display
  double get referenceFrequency => _referenceFrequency;

  /// Tempo typed or tapped in by the user for this song, if any.
  double? get bpmOverride => _bpmOverride;

  /// The detected tempo, which detection can get wrong (often by half/double).
  double? get detectedBpm => _pitchData?.metadata.bpm;

  /// The tempo everything should use: the user's value when set, else detected.
  double? get effectiveBpm => _bpmOverride ?? detectedBpm;

  void setBpmOverride(double? bpm) {
    final value = bpm == null ? null : bpm.clamp(20.0, 400.0).toDouble();
    if (_bpmOverride == value) return;
    _bpmOverride = value;
    notifyListeners();
  }

  // Getters - Job state (NEW)
  String? get currentJobId => _currentJobId;
  JobStatus? get jobStatus => _jobStatus;
  ProcessingStage? get processingStage => _processingStage;
  int get processingProgress => _processingProgress;
  int get stageProgress => _stageProgress;
  StageClock? get stageClock => _stageClock;
  double? get cpuPercent => _cpuPercent;
  String? get processingMessage => _processingMessage;
  bool get isUploading => _isUploading;
  bool get isProcessing => _isProcessing;

  // Getters - Error and loading
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isPreparingAudio => _isPreparingAudio;

  // Computed getters
  bool get hasData => _pitchData != null;
  bool get hasAudio => _audioBytes != null;
  bool get hasChords => _chordData != null;
  bool get isReady => hasAudio; // Ready when audio is available (pitch data is optional)
  bool get hasActiveJob => _currentJobId != null;
  bool get isJobComplete => _jobStatus == JobStatus.completed;
  bool get isJobFailed => _jobStatus == JobStatus.failed;
  bool get isJobProcessing => _jobStatus == JobStatus.processing;
  bool get canUpload => !_isUploading && !_isProcessing;

  // Setters with notification
  void setPitchData(ProcessedFramesData? data) {
    _pitchData = data;
    _errorMessage = null;
    notifyListeners();
  }

  void setAudioData(Uint8List? bytes, String? fileName) {
    _audioBytes = bytes;
    _audioFileName = fileName;
    _errorMessage = null;
    notifyListeners();
  }

  void renameAudioFile(String newName) {
    if (newName.trim().isEmpty) return;
    _audioFileName = newName.trim();
    notifyListeners();
  }

  // Setters for audio stems (NEW)
  void setOriginalAudio(Uint8List? audio) {
    _originalAudio = audio;
    notifyListeners();
  }

  void setVocalsAudio(Uint8List? audio) {
    _vocalsAudio = audio;
    notifyListeners();
  }

  void setInstrumentalAudio(Uint8List? audio) {
    _instrumentalAudio = audio;
    notifyListeners();
  }

  void setInstrumentData(InstrumentData? data) {
    _instrumentData = data;
    notifyListeners();
  }

  void setAllAudioStems({
    Uint8List? original,
    Uint8List? vocals,
    Uint8List? instrumental,
  }) {
    _originalAudio = original;
    _vocalsAudio = vocals;
    _instrumentalAudio = instrumental;
    notifyListeners();
  }

  void setPlaying(bool playing) {
    _isPlaying = playing;
    notifyListeners();
  }

  void setCurrentTime(double time) {
    _currentTime = time;
    notifyListeners();
  }

  void setDuration(double duration) {
    _duration = duration;
    notifyListeners();
  }

  void setChordData(ChordData? data) {
    _chordData = data;
    notifyListeners();
  }

  void setReferenceFrequency(double frequency) {
    _referenceFrequency = frequency.clamp(400.0, 480.0); // Common range: 400-480 Hz
    notifyListeners();
  }

  void setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  void setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void setPreparingAudio(bool preparing) {
    _isPreparingAudio = preparing;
    notifyListeners();
  }

  // Job management setters (NEW)

  void setCurrentJobId(String? jobId) {
    _currentJobId = jobId;
    notifyListeners();
  }

  void setJobStatus(JobStatus? status) {
    _jobStatus = status;
    notifyListeners();
  }

  void setProcessingStage(ProcessingStage? stage) {
    _processingStage = stage;
    notifyListeners();
  }

  void setProcessingProgress(int progress) {
    _processingProgress = progress.clamp(0, 100);
    notifyListeners();
  }

  void setUploading(bool uploading) {
    _isUploading = uploading;
    notifyListeners();
  }

  void setProcessing(bool processing) {
    _isProcessing = processing;
    notifyListeners();
  }

  /// Update job state from JobStatusResponse
  void updateJobState({
    required String jobId,
    required JobStatus status,
    ProcessingStage? stage,
    required int progress,
    int stageProgress = 0,
    String? message,
    StageClock? stageClock,
    double? cpuPercent,
  }) {
    _stageClock = stageClock;
    _cpuPercent = cpuPercent;
    _currentJobId = jobId;
    _jobStatus = status;
    _processingStage = stage;
    _processingProgress = progress.clamp(0, 100);
    _stageProgress = stageProgress.clamp(0, 100);
    _processingMessage = message;
    _isProcessing = status == JobStatus.processing || status == JobStatus.queued;
    notifyListeners();
  }

  /// Start upload process
  void startUpload() {
    _isUploading = true;
    _errorMessage = null;
    notifyListeners();
  }

  /// Complete upload and start processing
  void completeUpload(String jobId) {
    _isUploading = false;
    _currentJobId = jobId;
    _jobStatus = JobStatus.queued;
    _isProcessing = true;
    _processingProgress = 0;
    _processingMessage = null; // Clear any previous message
    notifyListeners();
  }

  /// Complete job processing
  void completeJob() {
    _isProcessing = false;
    _jobStatus = JobStatus.completed;
    _processingProgress = 100;
    notifyListeners();
  }

  /// Fail job processing
  void failJob(String errorMessage) {
    _isProcessing = false;
    _isUploading = false;
    _jobStatus = JobStatus.failed;
    _errorMessage = errorMessage;
    notifyListeners();
  }

  /// Cancel job processing
  void cancelJob() {
    _isProcessing = false;
    _isUploading = false;
    _jobStatus = JobStatus.cancelled;
    _processingStage = null;
    _processingProgress = 0;
    _stageProgress = 0;
    _processingMessage = null;
    notifyListeners();
  }

  /// Clear job state
  void clearJobState() {
    _currentJobId = null;
    _jobStatus = null;
    _processingStage = null;
    _processingProgress = 0;
    _stageProgress = 0;
    _processingMessage = null;
    _isUploading = false;
    _isProcessing = false;
    notifyListeners();
  }

  void reset() {
    _audioType = AudioContentType.mixed;
    _bpmOverride = null;
    _pitchData = null;
    _chordData = null;
    _audioBytes = null;
    _audioFileName = null;
    _isPlaying = false;
    _currentTime = 0;
    _duration = 0;
    _errorMessage = null;
    _isLoading = false;

    // Clear audio stems (NEW)
    _originalAudio = null;
    _vocalsAudio = null;
    _instrumentalAudio = null;
    _instrumentData = null;

    // Clear job state
    _currentJobId = null;
    _jobStatus = null;
    _processingStage = null;
    _processingProgress = 0;
    _stageProgress = 0;
    _processingMessage = null;
    _isUploading = false;
    _isProcessing = false;

    notifyListeners();
  }
}


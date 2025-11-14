import 'package:flutter/foundation.dart';
import '../services/audio_recorder_service.dart';

class RecordingState extends ChangeNotifier {
  final AudioRecorderService _audioService = AudioRecorderService();

  bool _isRecording = false;
  bool _hasPermissions = false;
  String? _permissionError;
  RecordingInfo? _currentRecordingInfo;
  AudioLevels _audioLevels = AudioLevels(micLevel: 0, systemLevel: 0);
  List<RecordingFile> _recordings = [];
  RecordingMode _recordingMode = RecordingMode.mixed;
  AudioFormat _audioFormat = AudioFormat.m4a;
  DateTime? _recordingStartTime;

  // Getters
  bool get isRecording => _isRecording;
  bool get hasPermissions => _hasPermissions;
  String? get permissionError => _permissionError;
  RecordingInfo? get currentRecordingInfo => _currentRecordingInfo;
  AudioLevels get audioLevels => _audioLevels;
  List<RecordingFile> get recordings => _recordings;
  RecordingMode get recordingMode => _recordingMode;
  AudioFormat get audioFormat => _audioFormat;
  DateTime? get recordingStartTime => _recordingStartTime;

  AudioRecorderService get audioService => _audioService;

  Duration get recordingDuration {
    if (_recordingStartTime == null) return Duration.zero;
    return DateTime.now().difference(_recordingStartTime!);
  }

  RecordingState() {
    _initialize();
  }

  Future<void> _initialize() async {
    await checkPermissions();
    await refreshRecordings();

    // Listen to audio levels
    _audioService.audioLevelsStream.listen((levels) {
      _audioLevels = levels;
      notifyListeners();
    });
  }

  Future<void> checkPermissions() async {
    final result = await _audioService.checkPermissions();
    _hasPermissions = result['granted'] == true;
    _permissionError = result['error'];
    notifyListeners();
  }

  void setRecordingMode(RecordingMode mode) {
    _recordingMode = mode;
    notifyListeners();
  }

  void setAudioFormat(AudioFormat format) {
    _audioFormat = format;
    notifyListeners();
  }

  Future<bool> startRecording() async {
    if (_isRecording) return false;

    try {
      final info = await _audioService.startRecording(
        mode: _recordingMode,
        format: _audioFormat,
      );

      if (info != null) {
        _isRecording = true;
        _currentRecordingInfo = info;
        _recordingStartTime = DateTime.now();
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      print('Error starting recording: $e');
      return false;
    }
  }

  Future<bool> stopRecording() async {
    if (!_isRecording) return false;

    try {
      final info = await _audioService.stopRecording();

      if (info != null) {
        _isRecording = false;
        _currentRecordingInfo = info;
        _recordingStartTime = null;
        _audioLevels = AudioLevels(micLevel: 0, systemLevel: 0);
        notifyListeners();

        // Refresh recordings list
        await refreshRecordings();
        return true;
      }
      return false;
    } catch (e) {
      print('Error stopping recording: $e');
      return false;
    }
  }

  Future<void> refreshRecordings() async {
    _recordings = await _audioService.getRecordingsList();
    notifyListeners();
  }

  Future<bool> deleteRecording(RecordingFile file) async {
    final success = await _audioService.deleteRecording(file.path);
    if (success) {
      await refreshRecordings();
    }
    return success;
  }

  @override
  void dispose() {
    _audioService.dispose();
    super.dispose();
  }
}

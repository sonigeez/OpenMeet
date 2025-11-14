import 'dart:async';
import 'package:flutter/services.dart';

enum RecordingMode {
  mixed,
  separate,
}

enum AudioFormat {
  wav,
  m4a,
  mp3,
}

class AudioLevels {
  final double micLevel;
  final double systemLevel;

  AudioLevels({
    required this.micLevel,
    required this.systemLevel,
  });

  factory AudioLevels.fromMap(Map<dynamic, dynamic> map) {
    return AudioLevels(
      micLevel: (map['micLevel'] as num?)?.toDouble() ?? 0.0,
      systemLevel: (map['systemLevel'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class RecordingInfo {
  final String startTime;
  final RecordingMode mode;
  final AudioFormat format;
  final Duration? duration;
  final List<String>? filePaths;

  RecordingInfo({
    required this.startTime,
    required this.mode,
    required this.format,
    this.duration,
    this.filePaths,
  });

  factory RecordingInfo.fromMap(Map<dynamic, dynamic> map) {
    return RecordingInfo(
      startTime: map['startTime'] ?? '',
      mode: RecordingMode.values.firstWhere(
        (e) => e.name == map['mode'],
        orElse: () => RecordingMode.mixed,
      ),
      format: AudioFormat.values.firstWhere(
        (e) => e.name == map['format'],
        orElse: () => AudioFormat.m4a,
      ),
      duration: map['duration'] != null
          ? Duration(seconds: (map['duration'] as num).toInt())
          : null,
      filePaths: map['filePaths'] != null
          ? List<String>.from(map['filePaths'])
          : null,
    );
  }
}

class RecordingFile {
  final String path;
  final String name;
  final int size;
  final DateTime date;
  final Duration duration;

  RecordingFile({
    required this.path,
    required this.name,
    required this.size,
    required this.date,
    required this.duration,
  });

  factory RecordingFile.fromMap(Map<dynamic, dynamic> map) {
    return RecordingFile(
      path: map['path'] ?? '',
      name: map['name'] ?? '',
      size: (map['size'] as num?)?.toInt() ?? 0,
      date: DateTime.tryParse(map['date'] ?? '') ?? DateTime.now(),
      duration: Duration(seconds: (map['duration'] as num?)?.toInt() ?? 0),
    );
  }

  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String get formattedDuration {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}

class AudioRecorderService {
  static const MethodChannel _methodChannel =
      MethodChannel('com.openmeet.audio_recorder/methods');
  static const EventChannel _eventChannel =
      EventChannel('com.openmeet.audio_recorder/audio_levels');

  Stream<AudioLevels>? _audioLevelsStream;
  StreamController<bool>? _recordingStateController;

  // Stream for recording state changes
  Stream<bool> get recordingStateStream {
    _recordingStateController ??= StreamController<bool>.broadcast();
    return _recordingStateController!.stream;
  }

  // Stream for audio levels
  Stream<AudioLevels> get audioLevelsStream {
    _audioLevelsStream ??= _eventChannel
        .receiveBroadcastStream()
        .map((event) => AudioLevels.fromMap(event as Map));
    return _audioLevelsStream!;
  }

  /// Check if microphone and screen recording permissions are granted
  Future<Map<String, dynamic>> checkPermissions() async {
    try {
      final result = await _methodChannel.invokeMethod('checkPermissions');
      return Map<String, dynamic>.from(result);
    } on PlatformException catch (e) {
      return {
        'granted': false,
        'error': e.message ?? 'Failed to check permissions',
      };
    }
  }

  /// Start recording audio
  ///
  /// [mode] - RecordingMode.mixed or RecordingMode.separate
  /// [format] - AudioFormat.wav, AudioFormat.m4a, or AudioFormat.mp3
  Future<RecordingInfo?> startRecording({
    RecordingMode mode = RecordingMode.mixed,
    AudioFormat format = AudioFormat.m4a,
  }) async {
    try {
      final result = await _methodChannel.invokeMethod('startRecording', {
        'mode': mode.name,
        'format': format.name,
      });

      _recordingStateController?.add(true);

      if (result['success'] == true) {
        return RecordingInfo.fromMap(result['info']);
      }
      return null;
    } on PlatformException catch (e) {
      throw Exception('Failed to start recording: ${e.message}');
    }
  }

  /// Stop the current recording
  Future<RecordingInfo?> stopRecording() async {
    try {
      final result = await _methodChannel.invokeMethod('stopRecording');

      _recordingStateController?.add(false);

      if (result['success'] == true) {
        return RecordingInfo.fromMap(result['info']);
      }
      return null;
    } on PlatformException catch (e) {
      throw Exception('Failed to stop recording: ${e.message}');
    }
  }

  /// Check if currently recording
  Future<bool> isRecording() async {
    try {
      final result = await _methodChannel.invokeMethod('isRecording');
      return result as bool;
    } on PlatformException catch (e) {
      print('Error checking recording state: ${e.message}');
      return false;
    }
  }

  /// Get list of all recordings
  Future<List<RecordingFile>> getRecordingsList() async {
    try {
      final result = await _methodChannel.invokeMethod('getRecordingsList');
      final List<dynamic> recordings = result as List<dynamic>;
      return recordings
          .map((item) => RecordingFile.fromMap(item as Map))
          .toList();
    } on PlatformException catch (e) {
      print('Error getting recordings list: ${e.message}');
      return [];
    }
  }

  /// Delete a recording file
  Future<bool> deleteRecording(String path) async {
    try {
      final result = await _methodChannel.invokeMethod('deleteRecording', {
        'path': path,
      });
      return result['success'] == true;
    } on PlatformException catch (e) {
      print('Error deleting recording: ${e.message}');
      return false;
    }
  }

  /// Get the output directory path
  Future<String> getOutputDirectory() async {
    try {
      final result = await _methodChannel.invokeMethod('getOutputDirectory');
      return result['path'] ?? '';
    } on PlatformException catch (e) {
      print('Error getting output directory: ${e.message}');
      return '';
    }
  }

  void dispose() {
    _recordingStateController?.close();
  }
}

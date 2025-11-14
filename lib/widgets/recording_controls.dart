import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/recording_state.dart';
import '../services/audio_recorder_service.dart';
import 'audio_level_meter.dart';

class RecordingControls extends StatefulWidget {
  const RecordingControls({Key? key}) : super(key: key);

  @override
  State<RecordingControls> createState() => _RecordingControlsState();
}

class _RecordingControlsState extends State<RecordingControls> {
  @override
  Widget build(BuildContext context) {
    return Consumer<RecordingState>(
      builder: (context, state, child) {
        return Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(state),
                const SizedBox(height: 24),
                if (!state.hasPermissions) _buildPermissionWarning(state),
                if (state.hasPermissions) ...[
                  _buildSettings(state),
                  const SizedBox(height: 24),
                  _buildAudioLevels(state),
                  const SizedBox(height: 24),
                  _buildRecordingButton(state),
                  if (state.isRecording) ...[
                    const SizedBox(height: 16),
                    _buildRecordingInfo(state),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(RecordingState state) {
    return Row(
      children: [
        Icon(
          state.isRecording ? Icons.fiber_manual_record : Icons.mic,
          color: state.isRecording ? Colors.red : Colors.grey[600],
          size: 32,
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Audio Recorder',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              state.isRecording ? 'Recording...' : 'Ready to record',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPermissionWarning(RecordingState state) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning, color: Colors.orange[700]),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Permissions Required',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            state.permissionError ?? 'Please grant microphone and screen recording permissions in System Preferences.',
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => state.checkPermissions(),
            child: const Text('Check Permissions'),
          ),
        ],
      ),
    );
  }

  Widget _buildSettings(RecordingState state) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Recording Mode',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              DropdownButton<RecordingMode>(
                value: state.recordingMode,
                isExpanded: true,
                onChanged: state.isRecording
                    ? null
                    : (mode) {
                        if (mode != null) {
                          state.setRecordingMode(mode);
                        }
                      },
                items: RecordingMode.values.map((mode) {
                  return DropdownMenuItem(
                    value: mode,
                    child: Text(
                      mode == RecordingMode.mixed
                          ? 'Mixed (Single File)'
                          : 'Separate Tracks',
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(width: 24),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Audio Format',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              DropdownButton<AudioFormat>(
                value: state.audioFormat,
                isExpanded: true,
                onChanged: state.isRecording
                    ? null
                    : (format) {
                        if (format != null) {
                          state.setAudioFormat(format);
                        }
                      },
                items: AudioFormat.values.map((format) {
                  return DropdownMenuItem(
                    value: format,
                    child: Text(format.name.toUpperCase()),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAudioLevels(RecordingState state) {
    return Column(
      children: [
        AudioLevelMeter(
          level: state.audioLevels.micLevel,
          label: 'Microphone Level',
          color: Colors.blue,
        ),
        const SizedBox(height: 16),
        AudioLevelMeter(
          level: state.audioLevels.systemLevel,
          label: 'System Audio Level',
          color: Colors.green,
        ),
      ],
    );
  }

  Widget _buildRecordingButton(RecordingState state) {
    return Center(
      child: SizedBox(
        width: 200,
        height: 60,
        child: ElevatedButton.icon(
          onPressed: () async {
            if (state.isRecording) {
              await state.stopRecording();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Recording saved')),
                );
              }
            } else {
              final success = await state.startRecording();
              if (!success && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Failed to start recording')),
                );
              }
            }
          },
          icon: Icon(
            state.isRecording ? Icons.stop : Icons.fiber_manual_record,
            size: 32,
          ),
          label: Text(
            state.isRecording ? 'Stop Recording' : 'Start Recording',
            style: const TextStyle(fontSize: 18),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: state.isRecording ? Colors.red : Colors.blue,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecordingInfo(RecordingState state) {
    return StreamBuilder<void>(
      stream: Stream.periodic(const Duration(seconds: 1)),
      builder: (context, snapshot) {
        final duration = state.recordingDuration;
        final hours = duration.inHours.toString().padLeft(2, '0');
        final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
        final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');

        return Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.red[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red[200]!),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '$hours:$minutes:$seconds',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    fontFeatureSettings: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

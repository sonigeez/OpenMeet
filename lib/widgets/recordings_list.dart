import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/recording_state.dart';
import '../services/audio_recorder_service.dart';
import 'audio_player_widget.dart';

class RecordingsList extends StatefulWidget {
  const RecordingsList({Key? key}) : super(key: key);

  @override
  State<RecordingsList> createState() => _RecordingsListState();
}

class _RecordingsListState extends State<RecordingsList> {
  String? _expandedRecordingPath;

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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Saved Recordings',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: () => state.refreshRecordings(),
                      tooltip: 'Refresh',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (state.recordings.isEmpty)
                  _buildEmptyState()
                else
                  _buildRecordingsList(state),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          children: [
            Icon(
              Icons.audiotrack,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No recordings yet',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start recording to create your first audio file',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordingsList(RecordingState state) {
    return Expanded(
      child: ListView.builder(
        itemCount: state.recordings.length,
        itemBuilder: (context, index) {
          final recording = state.recordings[index];
          final isExpanded = _expandedRecordingPath == recording.path;

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: isExpanded ? 4 : 1,
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.blue[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.audiotrack,
                      color: Colors.blue[700],
                    ),
                  ),
                  title: Text(
                    recording.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        DateFormat('MMM dd, yyyy • hh:mm a').format(recording.date),
                      ),
                      Text(
                        '${recording.formattedSize} • ${recording.formattedDuration}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(
                          isExpanded ? Icons.expand_less : Icons.play_arrow,
                        ),
                        onPressed: () {
                          setState(() {
                            _expandedRecordingPath =
                                isExpanded ? null : recording.path;
                          });
                        },
                        tooltip: isExpanded ? 'Collapse' : 'Play',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        color: Colors.red[400],
                        onPressed: () => _confirmDelete(context, state, recording),
                        tooltip: 'Delete',
                      ),
                    ],
                  ),
                ),
                if (isExpanded)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: AudioPlayerWidget(
                      filePath: recording.path,
                      fileName: recording.name,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    RecordingState state,
    RecordingFile recording,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Recording'),
        content: Text(
          'Are you sure you want to delete "${recording.name}"?\n\nThis action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await state.deleteRecording(recording);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? 'Recording deleted'
                  : 'Failed to delete recording',
            ),
          ),
        );
      }
      if (_expandedRecordingPath == recording.path) {
        setState(() {
          _expandedRecordingPath = null;
        });
      }
    }
  }
}

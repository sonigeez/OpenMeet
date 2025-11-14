import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models/recording_state.dart';
import 'widgets/recording_controls.dart';
import 'widgets/recordings_list.dart';

void main() {
  runApp(const OpenMeetAudioRecorder());
}

class OpenMeetAudioRecorder extends StatelessWidget {
  const OpenMeetAudioRecorder({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RecordingState(),
      child: MaterialApp(
        title: 'OpenMeet Audio Recorder',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.blue,
          useMaterial3: true,
          brightness: Brightness.light,
        ),
        home: const HomePage(),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // Sidebar
          NavigationRail(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() {
                _selectedIndex = index;
              });
            },
            labelType: NavigationRailLabelType.all,
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.mic_outlined),
                selectedIcon: Icon(Icons.mic),
                label: Text('Record'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.library_music_outlined),
                selectedIcon: Icon(Icons.library_music),
                label: Text('Recordings'),
              ),
            ],
          ),
          const VerticalDivider(thickness: 1, width: 1),
          // Main content
          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    switch (_selectedIndex) {
      case 0:
        return const RecordingPage();
      case 1:
        return const RecordingsPage();
      default:
        return const RecordingPage();
    }
  }
}

class RecordingPage extends StatelessWidget {
  const RecordingPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey[50],
      child: const Center(
        child: SizedBox(
          width: 800,
          child: RecordingControls(),
        ),
      ),
    );
  }
}

class RecordingsPage extends StatelessWidget {
  const RecordingsPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey[50],
      child: const RecordingsList(),
    );
  }
}

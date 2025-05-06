/* import 'package:flutter/material.dart';
import 'package:assets_audio_player/assets_audio_player.dart';

class MusicPodcastPage extends StatelessWidget {
  const MusicPodcastPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Music & Podcasts"),
          backgroundColor: Colors.teal,
          bottom: const TabBar(
            tabs: [Tab(text: "Music"), Tab(text: "Podcasts")],
          ),
        ),
        body: const TabBarView(children: [MusicTab(), PodcastTab()]),
      ),
    );
  }
}

class MusicTab extends StatelessWidget {
  const MusicTab({super.key});

  @override
  Widget build(BuildContext context) {
    final musicList = [
      {
        "title": "Calm Waves",
        "artist": "Ocean Sounds",
        "thumbnail": "assets/music/calm_waves.jpg",
        "audio": "assets/audio/calm_waves.mp3",
      },
      {
        "title": "Meditative Flow",
        "artist": "Zen Tunes",
        "thumbnail": "assets/music/meditative_flow.jpg",
        "audio": "assets/audio/meditative_flow.mp3",
      },
      {
        "title": "Sunrise Vibes",
        "artist": "Peaceful Morning",
        "thumbnail": "assets/music/sunrise_vibes.jpg",
        "audio": "assets/audio/sunrise_vibes.mp3",
      },
    ];

    return ListView.builder(
      itemCount: musicList.length,
      itemBuilder: (context, index) {
        final music = musicList[index];
        return ListTile(
          leading: Image.asset(
            music['thumbnail']!,
            width: 60,
            height: 60,
            fit: BoxFit.cover,
          ),
          title: Text(music['title']!),
          subtitle: Text(music['artist']!),
          trailing: IconButton(
            icon: const Icon(Icons.play_circle_fill),
            onPressed: () {
              final player = AssetsAudioPlayer.withId(music['title']!);
              player.open(
                Audio(music['audio']!),
                autoStart: true,
                showNotification: true,
              );
            },
          ),
        );
      },
    );
  }
}

class PodcastTab extends StatelessWidget {
  const PodcastTab({super.key});

  @override
  Widget build(BuildContext context) {
    final podcastList = [
      {
        "title": "Mental Wellness Tips",
        "host": "Dr. Smith",
        "thumbnail": "assets/podcasts/wellness_tips.jpg",
        "audio": "assets/audio/mental_wellness_tips.mp3",
      },
      {
        "title": "The Calm Mind",
        "host": "Mindful Hour",
        "thumbnail": "assets/podcasts/calm_mind.jpg",
        "audio": "assets/audio/the_calm_mind.mp3",
      },
      {
        "title": "Focus & Clarity",
        "host": "Productivity Hub",
        "thumbnail": "assets/podcasts/focus_clarity.jpg",
        "audio": "assets/audio/focus_and_clarity.mp3",
      },
    ];

    return ListView.builder(
      itemCount: podcastList.length,
      itemBuilder: (context, index) {
        final podcast = podcastList[index];
        return ListTile(
          leading: Image.asset(
            podcast['thumbnail']!,
            width: 60,
            height: 60,
            fit: BoxFit.cover,
          ),
          title: Text(podcast['title']!),
          subtitle: Text("Host: ${podcast['host']}"),
          trailing: IconButton(
            icon: const Icon(Icons.play_circle_fill),
            onPressed: () {
              final player = AssetsAudioPlayer.withId(podcast['title']!);
              player.open(
                Audio(podcast['audio']!),
                autoStart: true,
                showNotification: true,
              );
            },
          ),
        );
      },
    );
  }
}
 */
/* import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import 'package:mindmate/screens/balance/music_tab.dart';
import 'package:mindmate/screens/balance/podcast_tab.dart';
import 'package:logger/logger.dart';

final logger = Logger();

class MusicPodcastPage extends StatefulWidget {
  const MusicPodcastPage({super.key});

  @override
  State<MusicPodcastPage> createState() => _MusicPodcastPageState();
}

class _MusicPodcastPageState extends State<MusicPodcastPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _currentlyPlaying;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _playOrPause(String audioPath) async {
    try {
      if (_currentlyPlaying == audioPath && _audioPlayer.playing) {
        await _audioPlayer.pause();
      } else {
        if (_currentlyPlaying != audioPath) {
          await _audioPlayer.setAsset(audioPath);
          _currentlyPlaying = audioPath;
        }
        await _audioPlayer.play();
      }
      setState(() {});
    } catch (e, stacktrace) {
      logger.e("Audio playback error", error: e, stackTrace: stacktrace);
    }
  }

  bool _isPlaying(String audioPath) {
    return _audioPlayer.playing && _currentlyPlaying == audioPath;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Music & Podcasts"),
        backgroundColor: Colors.teal,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [Tab(text: "Music"), Tab(text: "Podcasts")],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          MusicTab(onPlayPause: _playOrPause, isPlaying: _isPlaying),
          PodcastTab(onPlayPause: _playOrPause, isPlaying: _isPlaying),
        ],
      ),
    );
  }
} */

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mindmate/screens/balance/music_tab.dart';
import 'package:mindmate/screens/balance/podcast_tab.dart';
import 'package:logger/logger.dart';

final logger = Logger();

class MusicPodcastPage extends StatefulWidget {
  const MusicPodcastPage({super.key});

  @override
  State<MusicPodcastPage> createState() => _MusicPodcastPageState();
}

class _MusicPodcastPageState extends State<MusicPodcastPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _currentlyPlaying;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    _audioPlayer.playerStateStream.listen((state) {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _playOrPause(String audioPath) async {
    try {
      if (_currentlyPlaying == audioPath && _audioPlayer.playing) {
        await _audioPlayer.pause();
      } else {
        if (_currentlyPlaying != audioPath) {
          await _audioPlayer.setAsset(audioPath);
          _currentlyPlaying = audioPath;
        }
        await _audioPlayer.play();
      }
    } catch (e, stacktrace) {
      logger.e("Audio playback error", error: e, stackTrace: stacktrace);
    }
  }

  bool _isPlaying(String audioPath) {
    return _audioPlayer.playing && _currentlyPlaying == audioPath;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Music & Podcasts"),
        backgroundColor: Colors.teal,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [Tab(text: "Music"), Tab(text: "Podcasts")],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          MusicTab(onPlayPause: _playOrPause, isPlaying: _isPlaying),
          PodcastTab(onPlayPause: _playOrPause, isPlaying: _isPlaying),
        ],
      ),
    );
  }
}

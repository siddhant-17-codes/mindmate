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

  Stream<Duration> get _positionStream => _audioPlayer.positionStream;
  Stream<Duration?> get _durationStream => _audioPlayer.durationStream;

  void _seekRelative(Duration offset) {
    final newPosition = _audioPlayer.position + offset;
    _audioPlayer.seek(newPosition);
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
          MusicTab(
            onPlayPause: _playOrPause,
            isPlaying: _isPlaying,
            positionStream: _positionStream,
            durationStream: _durationStream,
            seekForward: () => _seekRelative(const Duration(seconds: 10)),
            seekBackward: () => _seekRelative(const Duration(seconds: -10)),
            currentlyPlaying: _currentlyPlaying,
          ),
          PodcastTab(
            onPlayPause: _playOrPause,
            isPlaying: _isPlaying,
            positionStream: _positionStream,
            durationStream: _durationStream,
            seekForward: () => _seekRelative(const Duration(seconds: 10)),
            seekBackward: () => _seekRelative(const Duration(seconds: -10)),
            currentlyPlaying: _currentlyPlaying,
          ),
        ],
      ),
    );
  }
}
 */

import 'dart:async';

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
  StreamSubscription<PlayerState>? _playerState;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    // Cancelled in dispose: the player can still emit while it shuts
    // down, and setState on a closed screen throws.
    _playerState = _audioPlayer.playerStateStream.listen((state) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _playerState?.cancel();
    _audioPlayer.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _playOrPause(String audioPath) async {
    try {
      // If it's the same audio
      if (_currentlyPlaying == audioPath) {
        if (_audioPlayer.playing) {
          await _audioPlayer.pause();
        } else {
          await _audioPlayer.play(); // Resume from current position
        }
      } else {
        // Different audio → reset position and play from start
        await _audioPlayer.setAsset(audioPath);
        _currentlyPlaying = audioPath;
        await _audioPlayer.seek(Duration.zero);
        await _audioPlayer.play();
      }
    } catch (e, stacktrace) {
      logger.e("Audio playback error", error: e, stackTrace: stacktrace);
    }
  }

  bool _isPlaying(String audioPath) {
    return _audioPlayer.playing && _currentlyPlaying == audioPath;
  }

  Stream<Duration> get _positionStream => _audioPlayer.positionStream;
  Stream<Duration?> get _durationStream => _audioPlayer.durationStream;

  void _seekRelative(Duration offset) {
    final newPosition = _audioPlayer.position + offset;
    _audioPlayer.seek(newPosition);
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
          MusicTab(
            onPlayPause: _playOrPause,
            isPlaying: _isPlaying,
            positionStream: _positionStream,
            durationStream: _durationStream,
            seekForward: () => _seekRelative(const Duration(seconds: 10)),
            seekBackward: () => _seekRelative(const Duration(seconds: -10)),
            currentlyPlaying: _currentlyPlaying,
          ),
          PodcastTab(
            onPlayPause: _playOrPause,
            isPlaying: _isPlaying,
            positionStream: _positionStream,
            durationStream: _durationStream,
            seekForward: () => _seekRelative(const Duration(seconds: 10)),
            seekBackward: () => _seekRelative(const Duration(seconds: -10)),
            currentlyPlaying: _currentlyPlaying,
          ),
        ],
      ),
    );
  }
}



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
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    _audioPlayer.positionStream.listen((pos) {
      setState(() => _currentPosition = pos);
    });

    _audioPlayer.durationStream.listen((dur) {
      if (dur != null) {
        setState(() => _totalDuration = dur);
      }
    });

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

  void _seekTo(Duration position) {
    _audioPlayer.seek(position);
  }

  void _seekForward() {
    final newPosition = _currentPosition + const Duration(seconds: 10);
    if (newPosition < _totalDuration) {
      _seekTo(newPosition);
    }
  }

  void _seekBackward() {
    final newPosition = _currentPosition - const Duration(seconds: 10);
    _seekTo(newPosition >= Duration.zero ? newPosition : Duration.zero);
  }

  Widget _buildControls() {
    if (_currentlyPlaying == null) return const SizedBox.shrink();

    return Column(
      children: [
        Slider(
          min: 0,
          max: _totalDuration.inSeconds.toDouble(),
          value:
              _currentPosition.inSeconds
                  .clamp(0, _totalDuration.inSeconds)
                  .toDouble(),
          onChanged: (value) {
            _seekTo(Duration(seconds: value.toInt()));
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_formatDuration(_currentPosition)),
              Text(_formatDuration(_totalDuration)),
            ],
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.replay_10),
              iconSize: 32,
              onPressed: _seekBackward,
            ),
            IconButton(
              icon: Icon(
                _audioPlayer.playing ? Icons.pause_circle : Icons.play_circle,
              ),
              iconSize: 48,
              color: Colors.green,
              onPressed: () => _playOrPause(_currentlyPlaying!),
            ),
            IconButton(
              icon: const Icon(Icons.forward_10),
              iconSize: 32,
              onPressed: _seekForward,
            ),
          ],
        ),
      ],
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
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
      body: Column(
        children: [
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                MusicTab(onPlayPause: _playOrPause, isPlaying: _isPlaying),
                PodcastTab(onPlayPause: _playOrPause, isPlaying: _isPlaying),
              ],
            ),
          ),
          _buildControls(),
        ],
      ),
    );
  }
}
 */
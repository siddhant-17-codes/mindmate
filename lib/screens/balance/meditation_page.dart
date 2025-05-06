/* import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mindmate/screens/balance/meditation_tab.dart';

class MeditationPage extends StatefulWidget {
  const MeditationPage({super.key});

  @override
  State<MeditationPage> createState() => _MeditationPageState();
}

class _MeditationPageState extends State<MeditationPage> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _currentlyPlaying;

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
    } catch (e) {
      debugPrint("Audio Error: $e");
    }
    setState(() {});
  }

  bool _isPlaying(String audioPath) {
    return _audioPlayer.playing && _currentlyPlaying == audioPath;
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meditation'),
        backgroundColor: Colors.teal,
      ),
      body: MeditationTab(onPlayPause: _playOrPause, isPlaying: _isPlaying),
    );
  }
}
 */
/* import 'package:flutter/material.dart';
import 'dart:async';
import 'package:just_audio/just_audio.dart';

class MeditationPage extends StatefulWidget {
  const MeditationPage({super.key});

  @override
  State<MeditationPage> createState() => _MeditationPageState();
}

class _MeditationPageState extends State<MeditationPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late AudioPlayer _audioPlayer;
  late Timer _timer;
  Duration _elapsed = Duration.zero;
  bool _isMeditating = false;
  bool _soundOn = false;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    _audioPlayer.dispose();
    _timer.cancel();
    super.dispose();
  }

  void _startMeditation() {
    setState(() {
      _isMeditating = true;
      _elapsed = Duration.zero;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _elapsed += const Duration(seconds: 1);
      });
    });

    if (_soundOn) {
      _audioPlayer.setAsset("assets/audio/calm_background.mp3").then((_) {
        _audioPlayer.setLoopMode(LoopMode.one);
        _audioPlayer.play();
      });
    }
  }

  void _stopMeditation() {
    setState(() {
      _isMeditating = false;
    });
    _timer.cancel();
    _audioPlayer.stop();
  }

  String _formatDuration(Duration d) =>
      "${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Meditation"),
        backgroundColor: Colors.teal,
      ),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              double scale = 1 + (_controller.value * 0.2); // flower pulses
              return Transform.scale(
                scale: scale,
                child: Opacity(
                  opacity: 0.8 + (_controller.value * 0.2),
                  child: Image.asset(
                    'assets/flower.png',
                    width: 200,
                    height: 200,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 30),
          Text(
            _formatDuration(_elapsed),
            style: const TextStyle(fontSize: 28, color: Colors.black87),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: _isMeditating ? _stopMeditation : _startMeditation,
                icon: Icon(_isMeditating ? Icons.stop : Icons.play_arrow),
                label: Text(_isMeditating ? "Stop" : "Start"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
              ),
              const SizedBox(width: 16),
              IconButton(
                icon: Icon(
                  _soundOn ? Icons.volume_up : Icons.volume_off,
                  color: Colors.teal,
                ),
                onPressed: () {
                  setState(() {
                    _soundOn = !_soundOn;
                  });
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
 */

/* import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lottie/lottie.dart';

class MeditationPage extends StatefulWidget {
  const MeditationPage({super.key});

  @override
  State<MeditationPage> createState() => _MeditationPageState();
}

class _MeditationPageState extends State<MeditationPage> {
  final AudioPlayer _player = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _startMeditationMusic();
  }

  Future<void> _startMeditationMusic() async {
    try {
      await _player.setAsset('assets/audio/meditation_music.mp3');
      _player.setLoopMode(LoopMode.all);
      await _player.play();
    } catch (e) {
      debugPrint("Audio error: $e");
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 16, 16, 16),
      appBar: AppBar(
        title: const Text("Meditation"),
        backgroundColor: Colors.teal,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset(
              'assets/animation.json',
              repeat: true,
              reverse: true,
              animate: true,
              width: 300,
              height: 300,
            ),
            const SizedBox(height: 20),
            const Text(
              "Relax. Focus on the animation.\nLet your thoughts drift away.",
              style: TextStyle(color: Colors.white70, fontSize: 18),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
 */
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

class MeditationPage extends StatefulWidget {
  const MeditationPage({super.key});

  @override
  State<MeditationPage> createState() => _MeditationPageState();
}

class _MeditationPageState extends State<MeditationPage> {
  final AudioPlayer _player = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _startMeditationMusic();
  }

  Future<void> _startMeditationMusic() async {
    try {
      await _player.setAsset('assets/audio/breath-of-life.mp3');
      _player.setLoopMode(LoopMode.all);
      await _player.play();
    } catch (e) {
      debugPrint("Audio error: $e");
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 237, 235, 235),
      appBar: AppBar(
        title: const Text("Meditation"),
        backgroundColor: Colors.teal,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/animated.gif',
              width: 300,
              height: 300,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 20),
            const Text(
              "Relax. Focus on the animation.\nLet your thoughts drift away.",
              style: TextStyle(
                color: Color.fromARGB(179, 7, 7, 7),
                fontSize: 18,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

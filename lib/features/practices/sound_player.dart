import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Plays MindMate's own sounds (assets/sounds): one looping background
/// sound at a time, and a short chime on top.
abstract interface class SoundPlayer {
  /// Starts [name] (e.g. `rain`) on a loop, replacing any other sound.
  Future<void> loop(String name);

  /// Stops the loop, fading it out over a second unless [fade] is false.
  Future<void> stop({bool fade = true});

  /// A single soft bowl strike.
  Future<void> chime();
}

class AudioSoundPlayer implements SoundPlayer {
  final _loop = AudioPlayer(playerId: 'mm-loop');
  final _chime = AudioPlayer(playerId: 'mm-chime');
  Timer? _fade;

  static const _volume = 0.8;

  @override
  Future<void> loop(String name) async {
    _fade?.cancel();
    try {
      await _loop.stop();
      await _loop.setReleaseMode(ReleaseMode.loop);
      await _loop.setVolume(_volume);
      await _loop.play(AssetSource('sounds/$name.ogg'));
    } catch (_) {
      // Sound is a bonus; a practice still works in silence.
    }
  }

  @override
  Future<void> stop({bool fade = true}) async {
    _fade?.cancel();
    if (!fade) {
      await _safe(_loop.stop);
      return;
    }
    var v = _volume;
    final done = Completer<void>();
    _fade = Timer.periodic(const Duration(milliseconds: 80), (t) {
      v -= _volume / 12;
      if (v <= 0) {
        t.cancel();
        _safe(_loop.stop).whenComplete(done.complete);
      } else {
        _safe(() => _loop.setVolume(v));
      }
    });
    return done.future;
  }

  bool _chimeReady = false;

  @override
  Future<void> chime() async {
    try {
      if (!_chimeReady) {
        // The chime plays over the loop without taking audio focus from it.
        await _chime.setAudioContext(
          AudioContext(
            android: const AudioContextAndroid(
              audioFocus: AndroidAudioFocus.none,
            ),
          ),
        );
        _chimeReady = true;
      }
      await _chime.stop();
      await _chime.play(AssetSource('sounds/chime.ogg'), volume: 0.7);
    } catch (_) {}
  }

  Future<void> _safe(Future<void> Function() f) async {
    try {
      await f();
    } catch (_) {}
  }

  void dispose() {
    _fade?.cancel();
    _loop.dispose();
    _chime.dispose();
  }
}

final soundPlayerProvider = Provider<SoundPlayer>((ref) {
  final player = AudioSoundPlayer();
  ref.onDispose(player.dispose);
  return player;
});

/// The background sounds a guided practice can play, by file name.
const backgroundSounds = <String, String>{
  'bowls': 'Singing bowls',
  'rain': 'Rain',
  'ocean': 'Ocean waves',
  'drone': 'Soft hum',
};

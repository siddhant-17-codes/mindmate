import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

/// What actually makes sound: music, a looping nature layer under it, and
/// short one-off sounds (the bowl, breath cues). Replaced in tests.
abstract interface class AudioBackend {
  Future<void> playMusic(String asset, double volume);
  Future<void> pauseMusic();
  Future<void> resumeMusic();
  Future<void> stopMusic();
  Future<void> seekMusic(Duration to);
  Future<void> setMusicVolume(double v);
  Stream<Duration> get musicPosition;
  Stream<Duration> get musicDuration;
  Stream<void> get musicComplete;

  Future<void> startLayer(String asset, double volume);
  Future<void> setLayerVolume(double v);
  Future<void> stopLayer();

  Future<void> oneShot(String asset, double volume);
  void dispose();
}

/// The phone's player. Nature layers loop by crossfading two players a
/// couple of seconds before the end, so there is never a gap or click at
/// the loop point, on any phone or tablet.
class AudioPlayersBackend implements AudioBackend {
  AudioPlayersBackend() {
    // Music takes audio focus (other apps pause); the layer and cues mix
    // in with it instead of stopping it. Both keep playing with the screen
    // off, for falling asleep.
    _music.setAudioContext(
      AudioContextConfig(
        focus: AudioContextConfigFocus.gain,
        stayAwake: true,
      ).build(),
    );
    final mix = AudioContextConfig(
      focus: AudioContextConfigFocus.mixWithOthers,
      stayAwake: true,
    ).build();
    for (final p in [..._legs, _shot]) {
      p.setAudioContext(mix);
    }
    _music.setReleaseMode(ReleaseMode.stop);
  }

  final _music = AudioPlayer(playerId: 'mm-music');
  final _legs = [AudioPlayer(playerId: 'mm-layer-a'), AudioPlayer(playerId: 'mm-layer-b')];
  final _shot = AudioPlayer(playerId: 'mm-shot');
  int _leg = 0;
  Timer? _next;
  String? _layer;
  double _layerVolume = 0.5;
  final _fades = <AudioPlayer, Timer>{};

  static const _overlap = Duration(milliseconds: 2500);

  @override
  Future<void> playMusic(String asset, double volume) async {
    await _music.stop();
    await _music.setVolume(volume);
    await _music.play(AssetSource(asset));
  }

  @override
  Future<void> pauseMusic() => _music.pause();
  @override
  Future<void> resumeMusic() => _music.resume();
  @override
  Future<void> stopMusic() => _music.stop();
  @override
  Future<void> seekMusic(Duration to) => _music.seek(to);
  @override
  Future<void> setMusicVolume(double v) => _music.setVolume(v);
  @override
  Stream<Duration> get musicPosition => _music.onPositionChanged;
  @override
  Stream<Duration> get musicDuration => _music.onDurationChanged;
  @override
  Stream<void> get musicComplete => _music.onPlayerComplete;

  @override
  Future<void> startLayer(String asset, double volume) async {
    await stopLayer();
    _layer = asset;
    _layerVolume = volume;
    await _startLeg();
  }

  Future<void> _startLeg() async {
    final asset = _layer;
    if (asset == null) return;
    final p = _legs[_leg];
    await p.setReleaseMode(ReleaseMode.stop);
    await p.setVolume(0);
    await p.play(AssetSource(asset));
    _fade(p, 0, _layerVolume, const Duration(milliseconds: 1500));
    final length = await p.getDuration();
    if (length == null || length <= _overlap * 2) {
      // Could not read the length: let the player loop it itself.
      await p.setReleaseMode(ReleaseMode.loop);
      return;
    }
    _next?.cancel();
    _next = Timer(length - _overlap, () {
      if (_layer != asset) return;
      final old = p;
      _leg = 1 - _leg;
      _startLeg();
      _fade(old, _layerVolume, 0, _overlap, stopAfter: true);
    });
  }

  void _fade(
    AudioPlayer p,
    double from,
    double to,
    Duration over, {
    bool stopAfter = false,
  }) {
    _fades[p]?.cancel();
    const step = Duration(milliseconds: 60);
    final steps = (over.inMilliseconds / step.inMilliseconds).ceil();
    var i = 0;
    _fades[p] = Timer.periodic(step, (t) {
      i++;
      final k = (i / steps).clamp(0.0, 1.0);
      p.setVolume(from + (to - from) * k);
      if (k >= 1) {
        t.cancel();
        _fades.remove(p);
        if (stopAfter) p.stop();
      }
    });
  }

  @override
  Future<void> setLayerVolume(double v) async {
    _layerVolume = v;
    await _legs[_leg].setVolume(v);
  }

  @override
  Future<void> stopLayer() async {
    _layer = null;
    _next?.cancel();
    for (final p in _legs) {
      _fades[p]?.cancel();
      await p.stop();
    }
  }

  @override
  Future<void> oneShot(String asset, double volume) async {
    await _shot.stop();
    await _shot.play(AssetSource(asset), volume: volume);
  }

  @override
  void dispose() {
    _next?.cancel();
    for (final t in _fades.values) {
      t.cancel();
    }
    _music.dispose();
    for (final p in _legs) {
      p.dispose();
    }
    _shot.dispose();
  }
}

final audioBackendProvider = Provider<AudioBackend>((ref) {
  final b = AudioPlayersBackend();
  ref.onDispose(b.dispose);
  return b;
});

/// Plays the guided practices' background sound and short cues. Pages use
/// this; it is backed by the same player as the music.
abstract interface class SoundPlayer {
  /// Starts nature sound [name] (e.g. `rain`) on a loop.
  Future<void> loop(String name);

  /// Stops it, fading out unless [fade] is false.
  Future<void> stop({bool fade = true});

  /// A single soft bowl strike.
  Future<void> chime();

  /// The sound of one breath: in through the nose, the short extra sip of
  /// the calm sigh, or out through the mouth, lasting about [seconds].
  Future<void> breath(BreathMove move, double seconds);
}

/// MindMate's music player: one track at a time from [tracks], a nature
/// layer that can play under it (or alone), a sleep timer that fades
/// everything out, and the short cues guided practices use.
class MusicController extends ChangeNotifier implements SoundPlayer {
  MusicController(this._audio) {
    _subs
      ..add(_audio.musicPosition.listen((p) {
        position = p;
        notifyListeners();
      }))
      ..add(_audio.musicDuration.listen((d) {
        duration = d;
        notifyListeners();
      }))
      ..add(_audio.musicComplete.listen((_) => next()));
  }

  final AudioBackend _audio;
  final _subs = <StreamSubscription<void>>[];
  bool _closed = false;
  bool _notifyQueued = false;

  /// Riverpod does not allow a provider to change while the widget tree is
  /// being built or taken down. A page that stops its sound as it closes does
  /// exactly that, so a change made then waits until the frame is done.
  @override
  void notifyListeners() {
    if (_closed) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase != SchedulerPhase.persistentCallbacks) {
      super.notifyListeners();
      return;
    }
    if (_notifyQueued) return;
    _notifyQueued = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _notifyQueued = false;
      _tell();
    });
  }

  void _tell() {
    if (!_closed) super.notifyListeners();
  }

  Track? track;
  bool playing = false;
  Duration position = Duration.zero;
  Duration duration = Duration.zero;

  /// The nature layer playing, if any (natureLayers id).
  String? layer;
  double layerVolume = 0.45;
  double musicVolume = 0.9;

  /// Time left on the sleep timer.
  Duration? sleepLeft;

  /// The sleep timer chosen (15 min, 30 min…), while it runs.
  Duration? sleepChoice;
  Timer? _sleep;

  /// The last thing that went wrong, in plain words, until cleared.
  String? error;

  /// Something is playing or paused: show the mini player.
  bool get active => track != null || layer != null;

  List<Track> queue = tracks;

  Future<void> _safe(Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      error = 'Sound could not play on this phone ($e).';
      notifyListeners();
    }
  }

  void clearError() {
    error = null;
    notifyListeners();
  }

  /// Plays [t] from the start. [from] sets what Next and Previous move
  /// through (default: all tracks).
  Future<void> play(Track t, {List<Track>? from}) async {
    _fade?.cancel();
    if (from != null) queue = from;
    track = t;
    playing = true;
    position = Duration.zero;
    duration = Duration(seconds: t.seconds);
    error = null;
    notifyListeners();
    await _safe(() => _audio.playMusic('music/${t.id}.m4a', musicVolume));
  }

  Future<void> toggle() async {
    final t = track;
    if (t == null) {
      if (layer != null) await setLayer(null);
      return;
    }
    playing = !playing;
    notifyListeners();
    await _safe(playing ? _audio.resumeMusic : _audio.pauseMusic);
  }

  Future<void> next() async {
    final t = track;
    if (t == null || queue.isEmpty) return;
    final i = queue.indexWhere((q) => q.id == t.id);
    await play(queue[(i + 1) % queue.length]);
  }

  Future<void> previous() async {
    final t = track;
    if (t == null || queue.isEmpty) return;
    // A few seconds in, Previous restarts the track, like other players.
    if (position > const Duration(seconds: 4)) {
      await seek(0);
      return;
    }
    final i = queue.indexWhere((q) => q.id == t.id);
    await play(queue[(i - 1 + queue.length) % queue.length]);
  }

  /// Jumps to [fraction] (0–1) of the track.
  Future<void> seek(double fraction) async {
    final to = duration * fraction.clamp(0.0, 1.0);
    position = to;
    notifyListeners();
    await _safe(() => _audio.seekMusic(to));
  }

  /// Plays nature sound [id] under the music (or alone); null stops it.
  Future<void> setLayer(String? id) async {
    layer = id;
    notifyListeners();
    if (id == null) {
      await _safe(_audio.stopLayer);
    } else {
      await _safe(() => _audio.startLayer('sounds/$id.m4a', layerVolume));
    }
  }

  Future<void> setLayerVolume(double v) async {
    layerVolume = v;
    notifyListeners();
    await _safe(() => _audio.setLayerVolume(v));
  }

  /// Stops everything after [after], fading out; null cancels the timer.
  void setSleepTimer(Duration? after) {
    _sleep?.cancel();
    sleepLeft = after;
    sleepChoice = after;
    notifyListeners();
    if (after == null) return;
    _sleep = Timer.periodic(const Duration(seconds: 1), (t) {
      final left = (sleepLeft ?? Duration.zero) - const Duration(seconds: 1);
      sleepLeft = left;
      if (left <= Duration.zero) {
        t.cancel();
        sleepLeft = null;
        sleepChoice = null;
        fadeOutAll();
      }
      notifyListeners();
    });
  }

  Timer? _fade;

  /// Fades the music and the layer out over a few seconds, then stops.
  void fadeOutAll({Duration over = const Duration(seconds: 6)}) {
    _fade?.cancel();
    const steps = 20;
    var i = 0;
    _fade = Timer.periodic(over ~/ steps, (t) {
      i++;
      final k = 1 - i / steps;
      _safe(() => _audio.setMusicVolume(musicVolume * k));
      _safe(() => _audio.setLayerVolume(layerVolume * k));
      if (i >= steps) {
        t.cancel();
        stopAll();
      }
    });
  }

  /// Stops all sound and hides the mini player.
  Future<void> stopAll() async {
    _sleep?.cancel();
    _fade?.cancel();
    sleepLeft = null;
    sleepChoice = null;
    track = null;
    playing = false;
    layer = null;
    notifyListeners();
    await _safe(_audio.stopMusic);
    await _safe(_audio.stopLayer);
    await _safe(() => _audio.setMusicVolume(musicVolume));
  }

  // ---------- SoundPlayer, for the guided practices ----------

  @override
  Future<void> loop(String name) => setLayer(name);

  @override
  Future<void> stop({bool fade = true}) => setLayer(null);

  @override
  Future<void> chime() => _safe(() => _audio.oneShot('sounds/chime.m4a', 0.7));

  @override
  Future<void> breath(BreathMove move, double seconds) {
    final file = breathSound(move, seconds);
    if (file == null) return Future.value();
    return _safe(() => _audio.oneShot('sounds/$file.m4a', 0.75));
  }

  @override
  void dispose() {
    _closed = true;
    _sleep?.cancel();
    _fade?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}

/// The breath sound file for a step (assets/sounds, made by
/// tools/sounds/make_sounds.py): the recorded length nearest to [seconds].
/// None for a hold, which is silent.
String? breathSound(BreathMove move, double seconds) {
  int nearest(List<double> lengths) {
    var best = lengths.first;
    for (final l in lengths) {
      if ((l - seconds).abs() < (best - seconds).abs()) best = l;
    }
    return (best * 10).round();
  }

  return switch (move) {
    BreathMove.inhale => 'breath_in_${nearest(const [1.5, 2, 3, 4])}',
    BreathMove.topUp => 'breath_sip',
    BreathMove.exhale => 'breath_out_${nearest(const [3, 4, 4.5, 5, 6])}',
    BreathMove.hold => null,
  };
}

final musicProvider = ChangeNotifierProvider<MusicController>(
  (ref) => MusicController(ref.watch(audioBackendProvider)),
);

/// The sound for guided practices: the music player itself.
final soundPlayerProvider = Provider<SoundPlayer>(
  (ref) => ref.watch(musicProvider.notifier),
);

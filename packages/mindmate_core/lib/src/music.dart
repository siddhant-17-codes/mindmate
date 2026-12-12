/// MindMate's own music (composed by tools/music/compose.py) and the nature
/// sounds that can play under it (tools/sounds/make_sounds.py).
library;

enum MusicMood { sleep, calm, focus, lift }

extension MusicMoodLabel on MusicMood {
  String get label => switch (this) {
    MusicMood.sleep => 'Sleep',
    MusicMood.calm => 'Calm',
    MusicMood.focus => 'Focus',
    MusicMood.lift => 'Lift',
  };
}

class Track {
  const Track({
    required this.id,
    required this.title,
    required this.mood,
    required this.seconds,
    required this.about,
    required this.hue,
  });

  /// The file in assets/music, without `.m4a`.
  final String id;
  final String title;
  final MusicMood mood;

  /// Length of the recording.
  final int seconds;

  /// One line on the player: what it sounds like and when to play it.
  final String about;

  /// Colour of its cover, 0–360.
  final double hue;

  String get lengthLabel =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

const tracks = <Track>[
  Track(
    id: 'moonlit_piano',
    title: 'Moonlit piano',
    mood: MusicMood.sleep,
    seconds: 211,
    about: 'Slow solo piano, then soft strings. For winding down.',
    hue: 232,
  ),
  Track(
    id: 'starlight_lullaby',
    title: 'Starlight lullaby',
    mood: MusicMood.sleep,
    seconds: 245,
    about: 'A rocking waltz on celesta and music box. For falling asleep.',
    hue: 262,
  ),
  Track(
    id: 'breathe_with_me',
    title: 'Breathe with me',
    mood: MusicMood.calm,
    seconds: 247,
    about: 'Rises for 4 seconds, falls for 6. Breathe along with it.',
    hue: 200,
  ),
  Track(
    id: 'evening_raga',
    title: 'Evening raga',
    mood: MusicMood.calm,
    seconds: 151,
    about: 'Flute in raga Yaman over a tanpura drone. Unhurried.',
    hue: 28,
  ),
  Track(
    id: 'rainy_window',
    title: 'Rainy window',
    mood: MusicMood.calm,
    seconds: 144,
    about: 'Piano and cello that start low and turn hopeful.',
    hue: 214,
  ),
  Track(
    id: 'slow_bossa',
    title: 'Slow bossa',
    mood: MusicMood.calm,
    seconds: 165,
    about: 'Warm nylon guitar and flute. A slow evening with chai.',
    hue: 18,
  ),
  Track(
    id: 'deep_focus',
    title: 'Deep focus',
    mood: MusicMood.focus,
    seconds: 184,
    about: 'Steady kalimba patterns, nothing to follow. For study and work.',
    hue: 168,
  ),
  Track(
    id: 'night_lofi',
    title: 'Night lofi',
    mood: MusicMood.focus,
    seconds: 140,
    about: 'Electric piano, round bass, brushed drums. Easy focus.',
    hue: 284,
  ),
  Track(
    id: 'morning_light',
    title: 'Morning light',
    mood: MusicMood.lift,
    seconds: 108,
    about: 'Bright guitar and piano. For starting the day.',
    hue: 44,
  ),
  Track(
    id: 'open_sky',
    title: 'Open sky',
    mood: MusicMood.lift,
    seconds: 133,
    about: 'Strings and piano that build and open up. A little courage.',
    hue: 190,
  ),
];

Track? trackById(String id) {
  for (final t in tracks) {
    if (t.id == id) return t;
  }
  return null;
}

/// Nature sounds that loop under the music, or on their own.
class NatureLayer {
  const NatureLayer(this.id, this.name);

  /// The file in assets/sounds, without `.m4a`.
  final String id;
  final String name;
}

const natureLayers = <NatureLayer>[
  NatureLayer('rain', 'Rain'),
  NatureLayer('ocean', 'Ocean'),
  NatureLayer('night', 'Night'),
  NatureLayer('bowls', 'Bowls'),
  NatureLayer('drone', 'Hum'),
  NatureLayer('brown', 'Brown noise'),
];

NatureLayer? layerById(String id) {
  for (final l in natureLayers) {
    if (l.id == id) return l;
  }
  return null;
}

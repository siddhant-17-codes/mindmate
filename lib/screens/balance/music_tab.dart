/* import 'package:flutter/material.dart';
//import 'package:just_audio/just_audio.dart';

class MusicTab extends StatelessWidget {
  final Function(String) onPlayPause;
  final bool Function(String) isPlaying;

  const MusicTab({
    required this.onPlayPause,
    required this.isPlaying,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final musicList = [
      {
        "title": "Calm Waves",
        "artist": "Alaxander Nakarada",
        "thumbnail": "assets/music_img/calm_waves.jpg",
        "audio": "assets/audio/Alaxander Nakarada - Calm Waves.mp3",
      },
      {
        "title": "Meditative Flow",
        "artist": "Scott Buckley",
        "thumbnail": "assets/music_img/meditative_flow3.jpg",
        "audio": "assets/audio/Scott Buckley - Permafrost.mp3",
      },
      {
        "title": "Sunrise Vibes",
        "artist": "Oshóva ",
        "thumbnail": "assets/music_img/sunrise_vibes.jpg",
        "audio": "assets/audio/Oshóva - Moody Swing.mp3",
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
            icon: Icon(
              isPlaying(music['audio']!)
                  ? Icons.pause_circle
                  : Icons.play_circle_fill,
              color: const Color.fromARGB(255, 37, 230, 11),
              size: 32,
            ),
            onPressed: () => onPlayPause(music['audio']!),
          ),
        );
      },
    );
  }
}
 */

import 'package:flutter/material.dart';
import 'package:mindmate/utils/sized_image.dart';

class MusicTab extends StatelessWidget {
  final Function(String) onPlayPause;
  final bool Function(String) isPlaying;
  final Stream<Duration> positionStream;
  final Stream<Duration?> durationStream;
  final VoidCallback seekForward;
  final VoidCallback seekBackward;
  final String? currentlyPlaying;

  const MusicTab({
    required this.onPlayPause,
    required this.isPlaying,
    required this.positionStream,
    required this.durationStream,
    required this.seekForward,
    required this.seekBackward,
    required this.currentlyPlaying,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final musicList = [
      {
        "title": "Calm Waves",
        "artist": "Alaxander Nakarada",
        "thumbnail": "assets/music_img/calm_waves.jpg",
        "audio": "assets/audio/Alaxander Nakarada - Calm Waves.mp3",
      },
      {
        "title": "Meditative Flow",
        "artist": "Scott Buckley",
        "thumbnail": "assets/music_img/meditative_flow3.jpg",
        "audio": "assets/audio/Scott Buckley - Permafrost.mp3",
      },
      {
        "title": "Sunrise Vibes",
        "artist": "Oshóva",
        "thumbnail": "assets/music_img/sunrise_vibes.jpg",
        "audio": "assets/audio/Oshóva - Moody Swing.mp3",
      },

      {
        "title": "End This",
        "artist": "Evan King",
        "thumbnail": "assets/music_img/Evan King - End This.jpg",
        "audio": "assets/audio/Evan King - End This.mp3",
      },
      {
        "title": "The Epic Hero",
        "artist": "Keys Of Moon",
        "thumbnail": "assets/music_img/Keys Of Moon - The Epic Hero.jpg",
        "audio": "assets/audio/Keys Of Moon - The Epic Hero.mp3",
      },
      {
        "title": "Embrace",
        "artist": "Sappheiros",
        "thumbnail": "assets/music_img/sappheiros-embrace.jpg",
        "audio": "assets/audio/sappheiros-embrace.mp3",
      },
      {
        "title": "For Tommorrow",
        "artist": "Savfk",
        "thumbnail": "assets/music_img/Savfk - For Tomorrow.jpg",
        "audio": "assets/audio/Savfk - For Tomorrow.mp3",
      },
      {
        "title": "The Travelling Symphony",
        "artist": "Savfk",
        "thumbnail": "assets/music_img/Savfk - The Travelling Symphony.jpg",
        "audio": "assets/audio/Savfk - The Travelling Symphony.mp3",
      },
      {
        "title": "Sanctum",
        "artist": "Scott Buckley",
        "thumbnail": "assets/music_img/Scott Buckley - Sanctum.jpg",
        "audio": "assets/audio/Scott Buckley - Sanctum.mp3",
      },
      {
        "title": "World of Magic",
        "artist": "Scott Buckley",
        "thumbnail": "assets/music_img/Scott Buckley - World of Magic.jpg",
        "audio": "assets/audio/Scott Buckley - World of Magic.mp3",
      },
    ];

    return ListView.builder(
      itemCount: musicList.length,
      itemBuilder: (context, index) {
        final music = musicList[index];
        final isCurrent = currentlyPlaying == music['audio'];
        return Column(
          children: [
            ListTile(
              leading: Image(
                image: sizedAsset(context, music['thumbnail']!, 60),
                width: 60,
                height: 60,
                fit: BoxFit.cover,
              ),
              title: Text(music['title']!),
              subtitle: Text(music['artist']!),
              trailing: IconButton(
                icon: Icon(
                  isPlaying(music['audio']!)
                      ? Icons.pause_circle
                      : Icons.play_circle_fill,
                  color: const Color.fromARGB(255, 37, 230, 11),
                  size: 32,
                ),
                onPressed: () => onPlayPause(music['audio']!),
              ),
            ),
            if (isCurrent)
              StreamBuilder<Duration>(
                stream: positionStream,
                builder: (context, snapshotPos) {
                  final position = snapshotPos.data ?? Duration.zero;
                  return StreamBuilder<Duration?>(
                    stream: durationStream,
                    builder: (context, snapshotDur) {
                      final duration = snapshotDur.data ?? Duration.zero;
                      String twoDigits(int n) => n.toString().padLeft(2, '0');
                      String fmt(Duration d) =>
                          "${twoDigits(d.inMinutes)}:${twoDigits(d.inSeconds.remainder(60))}";

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.replay_10),
                              onPressed: seekBackward,
                            ),
                            Text(fmt(position)),
                            const Spacer(),
                            Text(fmt(duration)),
                            IconButton(
                              icon: const Icon(Icons.forward_10),
                              onPressed: seekForward,
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            const Divider(),
          ],
        );
      },
    );
  }
}

/* import 'package:flutter/material.dart';

class MusicTab extends StatelessWidget {
  final Function(String) onPlayPause;
  final bool Function(String) isPlaying;

  const MusicTab({
    required this.onPlayPause,
    required this.isPlaying,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final musicList = [
      {
        "title": "Calm Waves",
        "artist": "Alaxander Nakarada",
        "thumbnail": "assets/music_img/calm_waves.jpg",
        "audio": "assets/audio/Alaxander Nakarada - Calm Waves.mp3",
      },
      {
        "title": "Meditative Flow",
        "artist": "Scott Buckley",
        "thumbnail": "assets/music_img/meditative_flow3.jpg",
        "audio": "assets/audio/Scott Buckley - Permafrost.mp3",
      },
      {
        "title": "Sunrise Vibes",
        "artist": "Oshóva ",
        "thumbnail": "assets/music_img/sunrise_vibes.jpg",
        "audio": "assets/audio/Oshóva - Moody Swing.mp3",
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
            icon: Icon(
              isPlaying(music['audio']!)
                  ? Icons.pause_circle
                  : Icons.play_circle_fill,
              color: const Color.fromARGB(255, 37, 230, 11),
              size: 32,
            ),
            onPressed: () => onPlayPause(music['audio']!),
          ),
        );
      },
    );
  }
}
 */

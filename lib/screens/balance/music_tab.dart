import 'package:flutter/material.dart';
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

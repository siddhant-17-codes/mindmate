import 'package:flutter/material.dart';
//import 'package:just_audio/just_audio.dart';

class PodcastTab extends StatelessWidget {
  final Function(String) onPlayPause;
  final bool Function(String) isPlaying;

  const PodcastTab({
    required this.onPlayPause,
    required this.isPlaying,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final podcastList = [
      {
        "title": "The Therapist Burnout",
        "host": "Dr. Jen Blanchette",
        "thumbnail": "assets/podcast_img/Therapist Burnout.jpg",
        "audio": "assets/audio/TherapistBurnout.mp3",
      },
      {
        "title": "Guns & Mental Health",
        "host": "Witta Podcast",
        "thumbnail": "assets/podcast_img/Guns & Mental Health.jpg",
        "audio": "assets/audio/Guns and Mental Health.mp3",
      },
      {
        "title": "A Way Forward",
        "host": "Cmha Kelowna",
        "thumbnail": "assets/podcast_img/A way Forward.jpg",
        "audio": "assets/audio/A Way Forward.mp3",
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
            icon: Icon(
              isPlaying(podcast['audio']!)
                  ? Icons.pause_circle
                  : Icons.play_circle_fill,
              color: const Color.fromARGB(255, 37, 230, 11),
              size: 32,
            ),
            onPressed: () => onPlayPause(podcast['audio']!),
          ),
        );
      },
    );
  }
}

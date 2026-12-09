/* import 'package:flutter/material.dart';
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
 */

import 'package:flutter/material.dart';
import 'package:mindmate/utils/sized_image.dart';

class PodcastTab extends StatelessWidget {
  final Function(String) onPlayPause;
  final bool Function(String) isPlaying;
  final Stream<Duration> positionStream;
  final Stream<Duration?> durationStream;
  final VoidCallback seekForward;
  final VoidCallback seekBackward;
  final String? currentlyPlaying;

  const PodcastTab({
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

      {
        "title": "Focus on Yourself and Stay Silent",
        "host": "Tony Robbins",
        "thumbnail":
            "assets/podcast_img/FOCUS ON YOURSELF AND STAY SILENT IN 2025 - Powerful Motivational Speech _ Tony Robbins.jpg",
        "audio":
            "assets/audio/Motivation Daily by Motiversity-episode-FOCUS ON YOURSELF AND STAY SILENT IN 2025 - Powerful Motivational Speech _ Tony Robbins - Copy.mp3",
      },

      {
        "title": "Reasonably Happy - From Chaos to Cambridge",
        "host": "Paul Ollinger",
        "Guest": "Rob Henderson",
        "thumbnail":
            "assets/podcast_img/Reasonably Happy with Paul Ollinger.jpg",
        "audio":
            "assets/audio/Reasonably Happy with Paul Ollinger-episode-From Chaos to Cambridge - Rob Henderson.mp3",
      },

      {
        "title": "Mind Over Matter",

        "host": "Dr. Joe Dispenza",
        "thumbnail":
            "assets/podcast_img/Resilient Mind-episode-Mind Over Matter_ The connection between thoughts and well-being - Dr. Joe Dispenza.jpg",
        "audio":
            "assets/audio/The Resilient Mind-episode-Mind Over Matter_ The connection between thoughts and well-being - Dr. Joe Dispenza.mp3",
      },
      {
        "title": "You're only one Decision away!",
        "host": "Mel Robbins",
        "thumbnail":
            "assets/podcast_img/You Are Only One Decision Away - Mel Robbins.jpg",
        "audio":
            "assets/audio/The Resilient Mind-episode-You Are Only One Decision Away - Mel Robbins.mp3",
      },
      {
        "title": "Think It,Create It,Live It -The Science of Manifestation",
        "host": "Dr. Joe Dispenza",
        "thumbnail":
            "assets/podcast_img/Think It, Create It, Live It_ The Science of Manifestation - Dr. Joe Dispenza.jpg",
        "audio":
            "assets/audio/The Resilient Mind-episode-Think It, Create It, Live It_ The Science of Manifestation - Dr. Joe Dispenza.mp3",
      },
      {
        "title": "You're Not Done Yet!",
        "host": "Les Brown",
        "thumbnail": "assets/podcast_img/You're Not Done Yet! - Les Brown.jpg",
        "audio":
            "assets/audio/The Resilient Mind-episode-You're Not Done Yet! - Les Brown - Copy.mp3",
      },
      {
        "title": "Mental Mastery vs Mental Slavery - Why 99% Stay Trapped?",
        "host": "Yuval Noah Harari",
        "thumbnail":
            "assets/podcast_img/Mental Mastery vs. Mental Slavery_ Why 99  Stay Trapped - Yuval Noah Harari.jpg",
        "audio":
            "assets/audio/The Resilient Mind-episode-Mental Mastery vs. Mental Slavery_ Why 99% Stay Trapped - Yuval Noah Harari.mp3",
      },
    ];

    return ListView.builder(
      itemCount: podcastList.length,
      itemBuilder: (context, index) {
        final podcast = podcastList[index];
        final isCurrent = currentlyPlaying == podcast['audio'];
        return Column(
          children: [
            ListTile(
              leading: Image(
                image: sizedAsset(context, podcast['thumbnail']!, 60),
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
} */

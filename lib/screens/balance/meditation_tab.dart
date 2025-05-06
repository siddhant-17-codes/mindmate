/* import 'package:flutter/material.dart';

class MeditationTab extends StatelessWidget {
  final Function(String) onPlayPause;
  final bool Function(String) isPlaying;

  const MeditationTab({
    required this.onPlayPause,
    required this.isPlaying,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final meditationList = [
      {
        "title": "Focus Meditation",
        "description": "Improve your focus and clarity.",
        "thumbnail": "assets/meditation_img/focus.jpg",
        "audio": "assets/audio/meditation_focus.mp3",
      },
      {
        "title": "Breathing Meditation",
        "description": "Relax and breathe deeply.",
        "thumbnail": "assets/meditation_img/breathe.jpg",
        "audio": "assets/audio/meditation_breathe.mp3",
      },
      {
        "title": "Gratitude Meditation",
        "description": "Practice mindfulness and gratitude.",
        "thumbnail": "assets/meditation_img/gratitude.jpg",
        "audio": "assets/audio/meditation_gratitude.mp3",
      },
    ];

    return ListView.builder(
      itemCount: meditationList.length,
      itemBuilder: (context, index) {
        final item = meditationList[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            vertical: 8,
            horizontal: 16,
          ),
          leading: Image.asset(
            item['thumbnail']!,
            width: 60,
            height: 60,
            fit: BoxFit.cover,
          ),
          title: Text(item['title']!),
          subtitle: Text(item['description']!),
          trailing: IconButton(
            icon: Icon(
              isPlaying(item['audio']!)
                  ? Icons.pause_circle
                  : Icons.play_circle_fill,
              color: Colors.teal,
              size: 32,
            ),
            onPressed: () => onPlayPause(item['audio']!),
          ),
        );
      },
    );
  }
}
 */

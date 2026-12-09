import 'package:flutter/material.dart';

/// Placeholder for the Sounds section. The old screen played third-party
/// music and podcast episodes bundled inside the app (566 MB, unclear
/// licences). They were removed; MindMate's own sound library replaces them.
class MusicPodcastPage extends StatelessWidget {
  const MusicPodcastPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Sounds"),
        backgroundColor: Colors.teal,
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            "Calm sounds and guided sessions are being rebuilt.\n\n"
            "Until then, try Breathing or Meditation in Balance.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18),
          ),
        ),
      ),
    );
  }
}

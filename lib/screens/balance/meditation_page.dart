import 'package:flutter/material.dart';

/// A quiet screen to rest on. Background sound returns with MindMate's own
/// sound library (owned or public-domain audio, streamed on demand).
class MeditationPage extends StatelessWidget {
  const MeditationPage({super.key});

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

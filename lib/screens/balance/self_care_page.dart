/* import 'package:flutter/material.dart';

class SelfCarePage extends StatelessWidget {
  const SelfCarePage({super.key});

  final List<Map<String, String>> selfCareTips = const [
    {
      "title": "Take a Walk",
      "icon": "🚶‍♂️",
      "description": "Step outside and walk for 10–15 minutes in nature.",
    },
    {
      "title": "Hydrate",
      "icon": "💧",
      "description": "Drink a glass of water and stay refreshed.",
    },
    {
      "title": "Gratitude Note",
      "icon": "✍️",
      "description": "Write one thing you're grateful for today.",
    },
    {
      "title": "Stretch",
      "icon": "🧘",
      "description": "Do a few light stretches to relax your muscles.",
    },
    {
      "title": "Unplug from Screen",
      "icon": "📵",
      "description": "Take a 30-minute break from all screens.",
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Self-Care Tips"),
        backgroundColor: Colors.teal,
      ),
      body: ListView.builder(
        itemCount: selfCareTips.length,
        padding: const EdgeInsets.all(16),
        itemBuilder: (context, index) {
          final tip = selfCareTips[index];
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            elevation: 4,
            child: ListTile(
              leading: Text(tip["icon"]!, style: const TextStyle(fontSize: 32)),
              title: Text(
                tip["title"]!,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(tip["description"]!),
            ),
          );
        },
      ),
    );
  }
}
 */

import 'package:flutter/material.dart';
import 'self_care_detail_page.dart';

class SelfCarePage extends StatelessWidget {
  const SelfCarePage({super.key});

  final List<Map<String, dynamic>> selfCareTips = const [
    {
      "title": "Take a Walk",
      "icon": "🚶‍♂️",
      "description": "Step outside and walk for 10–15 minutes in nature.",
      "steps": [
        "Put on comfortable shoes.",
        "Choose a peaceful route (like a park).",
        "Walk mindfully, focusing on your breath.",
        "Observe nature around you.",
      ],
      "benefits": [
        "Boosts mood and energy.",
        "Improves cardiovascular health.",
        "Reduces stress levels.",
      ],
    },
    {
      "title": "Hydrate",
      "icon": "💧",
      "description": "Drink a glass of water and stay refreshed.",
      "steps": [
        "Fill a clean glass or bottle with water.",
        "Sit down and drink slowly.",
        "Take deep breaths in between sips.",
      ],
      "benefits": [
        "Improves brain function.",
        "Aids digestion.",
        "Prevents fatigue and headaches.",
      ],
    },
    {
      "title": "Gratitude Note",
      "icon": "✍️",
      "description": "Write one thing you're grateful for today.",
      "steps": [
        "Find a quiet spot with your journal or notes app.",
        "Reflect on something positive from today.",
        "Write it down and feel the emotion fully.",
      ],
      "benefits": [
        "Increases positivity.",
        "Improves self-esteem.",
        "Reduces negative emotions.",
      ],
    },
    {
      "title": "Stretch",
      "icon": "🧘",
      "description": "Do a few light stretches to relax your muscles.",
      "steps": [
        "Stand or sit upright.",
        "Stretch arms overhead and take a deep breath.",
        "Gently rotate neck and shoulders.",
        "Touch your toes if comfortable.",
      ],
      "benefits": [
        "Relieves muscle tension.",
        "Improves posture.",
        "Enhances flexibility.",
      ],
    },
    {
      "title": "Unplug from Screen",
      "icon": "📵",
      "description": "Take a 30-minute break from all screens.",
      "steps": [
        "Put your phone on airplane mode or silent.",
        "Engage in a screen-free activity (e.g., read a book).",
        "Avoid checking notifications.",
        "Take deep breaths or meditate if needed.",
      ],
      "benefits": [
        "Reduces eye strain.",
        "Improves sleep quality.",
        "Increases focus and presence.",
      ],
    },
    {
      "title": "Mindful Breathing",
      "icon": "🌬️",
      "description": "Spend a few minutes focusing on your breath.",
      "steps": [
        "Sit comfortably and close your eyes.",
        "Inhale slowly for 4 seconds.",
        "Hold your breath for 4 seconds.",
        "Exhale slowly for 4 seconds.",
        "Repeat for 5–10 rounds.",
      ],
      "benefits": [
        "Reduces anxiety and stress.",
        "Improves focus and clarity.",
        "Promotes relaxation and calm.",
      ],
    },
    {
      "title": "Listen to Music",
      "icon": "🎧",
      "description": "Play your favorite calming or uplifting music.",
      "steps": [
        "Choose a playlist or album you enjoy.",
        "Find a quiet space to sit or lie down.",
        "Close your eyes and listen mindfully.",
        "Focus on how the music makes you feel.",
      ],
      "benefits": [
        "Elevates mood.",
        "Reduces stress hormones.",
        "Boosts creativity and emotional release.",
      ],
    },
    {
      "title": "Read a Book",
      "icon": "📖",
      "description": "Read a few pages of a book you love or want to explore.",
      "steps": [
        "Choose a book that interests you.",
        "Turn off notifications and distractions.",
        "Read for at least 10–20 minutes.",
        "Reflect on what you’ve read afterward.",
      ],
      "benefits": [
        "Improves concentration.",
        "Inspires imagination.",
        "Provides mental escape and learning.",
      ],
    },
    {
      "title": "Take a Power Nap",
      "icon": "😴",
      "description": "Recharge with a short, refreshing nap.",
      "steps": [
        "Set an alarm for 15–20 minutes.",
        "Lie in a quiet, comfortable space.",
        "Close your eyes and relax your muscles.",
        "Let your mind drift into rest.",
      ],
      "benefits": [
        "Restores energy.",
        "Enhances alertness and memory.",
        "Reduces fatigue and improves mood.",
      ],
    },
    {
      "title": "Declutter a Space",
      "icon": "🧹",
      "description":
          "Organize or clean a small space like your desk or drawer.",
      "steps": [
        "Pick a small area (desk, shelf, drawer).",
        "Remove items and wipe the surface.",
        "Sort what you need and don’t need.",
        "Put things back neatly and donate or discard the rest.",
      ],
      "benefits": [
        "Creates a sense of control and clarity.",
        "Reduces visual stress.",
        "Boosts productivity and calm.",
      ],
    },
    {
      "title": "Digital Detox",
      "icon": "📴",
      "description": "Take a complete break from digital devices for 1 hour.",
      "steps": [
        "Turn off notifications or switch to airplane mode.",
        "Put away your phone, laptop, and tablet.",
        "Engage in a screen-free activity (like journaling, walking, or drawing).",
        "Reflect on how you feel after the break.",
      ],
      "benefits": [
        "Reduces eye and brain fatigue.",
        "Improves mindfulness and presence.",
        "Supports better sleep and focus.",
      ],
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Self-Care Tips"),
        backgroundColor: Colors.teal,
      ),
      body: ListView.builder(
        itemCount: selfCareTips.length,
        padding: const EdgeInsets.all(16),
        itemBuilder: (context, index) {
          final tip = selfCareTips[index];
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            elevation: 4,
            child: ListTile(
              leading: Text(tip["icon"], style: const TextStyle(fontSize: 32)),
              title: Text(
                tip["title"],
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(tip["description"]),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SelfCareDetailPage(tip: tip),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

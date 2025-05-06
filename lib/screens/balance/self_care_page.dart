import 'package:flutter/material.dart';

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

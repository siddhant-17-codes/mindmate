import 'package:flutter/material.dart';

class YogaPage extends StatelessWidget {
  const YogaPage({super.key});

  final List<Map<String, String>> yogaPoses = const [
    {
      "title": "Mountain Pose",
      "image": "assets/elements/mountain_pose.jpg",
      "description": "A basic standing pose for grounding and balance.",
    },
    {
      "title": "Child's Pose",
      "image": "assets/elements/child_pose.jpg",
      "description": "A restful pose that stretches the lower back.",
    },
    {
      "title": "Pigeon Pose",
      "image": "assets/elements/pigeon_pose.png",
      "description": "A common pose that stretches the whole body.",
    },
    {
      "title": "Warrior I",
      "image": "assets/elements/warrior_pose.jpg",
      "description": "A strength-building pose that boosts confidence.",
    },
    {
      "title": "Eagle Pose",
      "image": "assets/elements/eagle_pose.png",
      "description":
          "A standing balance pose that stretches the shoulders, hips, and thighs while improving focus and coordination.",
    },
    {
      "title": "Plank Pose",
      "image": "assets/elements/plank_pose.png",
      "description":
          "A core-strengthening pose that builds endurance and stability through the arms, shoulders, and abdomen.",
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        //flexibleSpace: Image.asset("assets/memphis.png", fit: BoxFit.cover),
        title: const Text("Yoga Guide"),
        backgroundColor: Colors.teal,
        /* backgroundColor: Colors.transparent,
        title: const Text("Yoga Guide"),
        centerTitle: true, */
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: yogaPoses.length,
        itemBuilder: (context, index) {
          final pose = yogaPoses[index];
          return Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            elevation: 4,
            margin: const EdgeInsets.symmetric(vertical: 10),
            child: ListTile(
              leading: Image.asset(
                pose["image"]!,
                width: 60,
                height: 60,
                fit: BoxFit.cover,
              ),
              title: Text(
                pose["title"]!,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(pose["description"]!),
              onTap: () {
                // You can navigate to a detail page later if needed.
              },
            ),
          );
        },
      ),
    );
  }
}

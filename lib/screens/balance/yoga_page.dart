/* import 'package:flutter/material.dart';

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
 */

import 'package:flutter/material.dart';
import 'package:mindmate/utils/sized_image.dart';
import 'yoga_detail_page.dart'; // You'll create this file next

class YogaPage extends StatelessWidget {
  const YogaPage({super.key});

  final List<Map<String, dynamic>> yogaPoses = const [
    {
      "title": "Mountain Pose",
      "image": "assets/elements/mountain_pose.jpg",
      "description": "A basic standing pose for grounding and balance.",
      "steps": [
        "Stand tall with feet together.",
        "Arms at sides with palms facing forward.",
        "Distribute your weight evenly.",
        "Hold and breathe deeply for a few moments.",
      ],
      "benefits": [
        "Improves posture",
        "Increases awareness",
        "Promotes balance and calmness",
      ],
    },
    {
      "title": "Child's Pose",
      "image": "assets/elements/child_pose.jpg",
      "description": "A restful pose that stretches the lower back.",
      "steps": [
        "Kneel on the mat and bring your big toes together.",
        "Separate your knees about hip-width apart.",
        "Sit back on your heels.",
        "Stretch your arms forward and rest your forehead on the mat.",
        "Breathe deeply and relax your body.",
      ],
      "benefits": [
        "Gently stretches hips, thighs, and ankles",
        "Relieves stress and fatigue",
        "Calms the mind and body",
        "Improves flexibility of the spine",
      ],
    },
    {
      "title": "Pigeon Pose",
      "image": "assets/elements/pigeon_pose.png",
      "description": "A common pose that stretches the whole body.",
      "steps": [
        "Begin in a tabletop position.",
        "Bring your right knee forward toward your right wrist.",
        "Extend your left leg straight back behind you.",
        "Lower your torso down over your right leg.",
        "Rest on your forearms or stretch your arms forward.",
        "Breathe deeply and hold.",
      ],
      "benefits": [
        "Opens the hips and stretches hip flexors",
        "Relieves tension and stress",
        "Improves posture and alignment",
        "Helps alleviate lower back pain",
      ],
    },
    {
      "title": "Warrior I",
      "image": "assets/elements/warrior_pose.jpg",
      "description": "A strength-building pose that boosts confidence.",
      "steps": [
        "Start in a standing position, step one foot back.",
        "Bend your front knee at a 90-degree angle.",
        "Raise both arms overhead, palms facing each other.",
        "Square your hips and chest forward.",
        "Hold the pose while breathing deeply.",
      ],
      "benefits": [
        "Strengthens legs, arms, and back",
        "Increases stamina and focus",
        "Opens chest and lungs",
        "Improves balance and stability",
      ],
    },
    {
      "title": "Eagle Pose",
      "image": "assets/elements/eagle_pose.png",
      "description":
          "A standing balance pose that stretches the shoulders, hips, and thighs while improving focus and coordination.",
      "steps": [
        "Stand tall and slightly bend your knees.",
        "Wrap your right thigh over your left thigh.",
        "Cross your right arm under the left and press palms together.",
        "Lift elbows and keep fingers pointing upward.",
        "Hold the pose and maintain your balance.",
      ],
      "benefits": [
        "Improves balance and concentration",
        "Stretches shoulders, thighs, and hips",
        "Strengthens legs and ankles",
        "Releases tension in upper back",
      ],
    },
    {
      "title": "Plank Pose",
      "image": "assets/elements/plank_pose.png",
      "description":
          "A core-strengthening pose that builds endurance and stability through the arms, shoulders, and abdomen.",
      "steps": [
        "Start on hands and knees.",
        "Step feet back to align shoulders, hips, and ankles.",
        "Engage core and keep your back flat.",
        "Hold your gaze down to keep neck neutral.",
        "Maintain a straight line from head to heels.",
      ],
      "benefits": [
        "Strengthens core, shoulders, arms, and legs",
        "Improves posture and balance",
        "Enhances endurance and stability",
        "Supports overall body alignment",
      ],
    },

    // Add other poses similarly...
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Yoga Guide"),
        backgroundColor: Colors.teal,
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
              leading: Image(
                image: sizedAsset(context, pose["image"]!, 60),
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
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => YogaDetailPage(pose: pose)),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

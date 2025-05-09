import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MoodAssessmentOptionsPage extends StatelessWidget {
  const MoodAssessmentOptionsPage({super.key});

  final List<String> moods = const [
    'Anxiety',
    'Depression',
    'Anger',
    'Sleep Disturbance',
    'Panic Disorder',
    'Resilience',
    'Heartbreak',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Mood \nfor Assessment')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView.builder(
          itemCount: moods.length,
          itemBuilder: (context, index) {
            return Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 4,
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: ListTile(
                title: Text(
                  moods[index],
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Get.toNamed('/mood-assessment', arguments: moods[index]);
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

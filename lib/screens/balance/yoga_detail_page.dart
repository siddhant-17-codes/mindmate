import 'package:flutter/material.dart';

class YogaDetailPage extends StatelessWidget {
  final Map<String, dynamic> pose;

  const YogaDetailPage({super.key, required this.pose});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(pose["title"]), backgroundColor: Colors.teal),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Image.asset(
                pose["image"],
                width: double.infinity,
                height: 200,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "Steps",
              style: Theme.of(context).textTheme.titleLarge!.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.teal[800],
              ),
            ),
            const SizedBox(height: 8),
            ...pose["steps"].map<Widget>(
              (step) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text("• $step", style: const TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "Benefits",
              style: Theme.of(context).textTheme.titleLarge!.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.teal[800],
              ),
            ),
            const SizedBox(height: 8),
            ...pose["benefits"].map<Widget>(
              (benefit) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text("✓ $benefit", style: const TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

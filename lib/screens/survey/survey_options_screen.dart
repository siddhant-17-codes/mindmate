/* import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SurveyOptionsScreen extends StatelessWidget {
  const SurveyOptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose Survey')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            SurveyOptionCard(
              title: 'Mental Health Assessment',
              description: 'Evaluate your mental well-being',
              route: '/survey-intro',
            ),
            const SizedBox(height: 16),
            SurveyOptionCard(
              title: 'Night Check-In',
              description: 'Reflect on your day',
              route: '/night-checkin-intro',
            ),
          ],
        ),
      ),
    );
  }
}

class SurveyOptionCard extends StatelessWidget {
  final String title;
  final String description;
  final String route;

  const SurveyOptionCard({
    super.key,
    required this.title,
    required this.description,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Get.toNamed(route),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: ListTile(
            title: Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            subtitle: Text(description),
            trailing: const Icon(Icons.arrow_forward_ios),
          ),
        ),
      ),
    );
  }
}
 */

import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SurveyOptionsScreen extends StatefulWidget {
  const SurveyOptionsScreen({super.key});

  @override
  State<SurveyOptionsScreen> createState() => _SurveyOptionsScreenState();
}

class _SurveyOptionsScreenState extends State<SurveyOptionsScreen> {
  @override
  void initState() {
    super.initState();

    final args = Get.arguments;
    if (args != null && args['showThankYou'] == true) {
      // Delay to ensure context is ready
      Future.delayed(Duration.zero, () {
        Get.snackbar(
          'Assessment Completed',
          'Thank you for giving the assessment!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color.fromARGB(255, 244, 247, 244),
          colorText: Colors.black,
          duration: Duration(seconds: 3),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose Survey')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            SurveyOptionCard(
              title: 'Mental Health Assessment',
              description: 'Evaluate your mental well-being',
              route: '/survey-intro',
            ),
            const SizedBox(height: 16),
            SurveyOptionCard(
              title: 'Night Check-In',
              description: 'Reflect on your day',
              route: '/night-checkin-intro',
            ),
            SurveyOptionCard(
              title: 'Mood-Based Assessment',
              description: 'Assess your emotional health across key areas',
              route: '/mood-assessment-options',
            ),
          ],
        ),
      ),
    );
  }
}

class SurveyOptionCard extends StatelessWidget {
  final String title;
  final String description;
  final String route;

  const SurveyOptionCard({
    super.key,
    required this.title,
    required this.description,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Get.toNamed(route),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: ListTile(
            title: Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            subtitle: Text(description),
            trailing: const Icon(Icons.arrow_forward_ios),
          ),
        ),
      ),
    );
  }
}

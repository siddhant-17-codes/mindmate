import 'package:flutter/material.dart';

class SelfCareDetailPage extends StatelessWidget {
  final Map<String, dynamic> tip;

  const SelfCareDetailPage({super.key, required this.tip});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tip['title']), backgroundColor: Colors.teal),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tip['icon'], style: const TextStyle(fontSize: 48)),
            const SizedBox(height: 10),
            Text(tip['description'], style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 20),
            if (tip['steps'] != null) ...[
              const Text(
                'How to do it:',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...List<Widget>.generate(
                tip['steps'].length,
                (i) => ListTile(
                  leading: CircleAvatar(
                    radius: 12,
                    backgroundColor: Colors.teal.shade200,
                    child: Text(
                      "${i + 1}",
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  title: Text(tip['steps'][i]),
                  dense: true,
                ),
              ),
            ],
            const SizedBox(height: 20),
            if (tip['benefits'] != null) ...[
              const Text(
                'Benefits:',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...List<Widget>.generate(
                tip['benefits'].length,
                (i) => ListTile(
                  leading: const Icon(Icons.check_circle, color: Colors.teal),
                  title: Text(tip['benefits'][i]),
                  dense: true,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

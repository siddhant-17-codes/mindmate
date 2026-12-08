import 'package:flutter/material.dart';

/// Shown for the moment between launch and the first auth event.
/// AuthController replaces it with home, onboarding or the welcome page.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F2),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/logoicon.png', width: 88, height: 88),
            const SizedBox(height: 24),
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: Color(0xFF4F6F58),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

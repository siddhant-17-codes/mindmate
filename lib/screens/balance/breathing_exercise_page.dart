/* import 'dart:async';
import 'package:flutter/material.dart';

class BreathingExercisePage extends StatefulWidget {
  const BreathingExercisePage({super.key});

  @override
  State<BreathingExercisePage> createState() => _BreathingExercisePageState();
}

class _BreathingExercisePageState extends State<BreathingExercisePage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  late Timer _timer;

  final List<String> _phases = ['Inhale', 'Hold', 'Exhale'];
  int _phaseIndex = 0;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _animation = Tween<double>(
      begin: 100.0,
      end: 200.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _startPhaseTimer();
  }

  void _startPhaseTimer() {
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      setState(() {
        _phaseIndex = (_phaseIndex + 1) % _phases.length;
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentPhase = _phases[_phaseIndex];
    return Scaffold(
      appBar: AppBar(
        title: const Text("Breathing Exercise"),
        backgroundColor: Colors.teal,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return Container(
                  width: _animation.value,
                  height: _animation.value,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.tealAccent,
                  ),
                );
              },
            ),
            const SizedBox(height: 40),
            Text(
              currentPhase,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.teal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
 */

import 'dart:async';
import 'package:flutter/material.dart';

class BreathingExercisePage extends StatefulWidget {
  const BreathingExercisePage({super.key});

  @override
  State<BreathingExercisePage> createState() => _BreathingExercisePageState();
}

class _BreathingExercisePageState extends State<BreathingExercisePage>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _animation;
  Timer? _timer;

  final List<String> _phases = ['Inhale', 'Hold', 'Exhale'];
  int _phaseIndex = 0;
  bool _isBreathing = false;

  void _startBreathing() {
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _animation = Tween<double>(
      begin: 100.0,
      end: 200.0,
    ).animate(CurvedAnimation(parent: _controller!, curve: Curves.easeInOut));

    _timer = Timer.periodic(const Duration(seconds: 2), (_) {
      setState(() {
        _phaseIndex = (_phaseIndex + 1) % _phases.length;
      });
    });

    setState(() {
      _isBreathing = true;
    });
  }

  void _stopBreathing() {
    _controller?.stop();
    _controller?.dispose();
    _controller = null;
    _animation = null;

    _timer?.cancel();
    _timer = null;

    setState(() {
      _phaseIndex = 0;
      _isBreathing = false;
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentPhase = _phases[_phaseIndex];

    return Scaffold(
      appBar: AppBar(
        //flexibleSpace: Image.asset("assets/memphis.png"),
        title: const Text("Breathing Exercise"),
        backgroundColor: Colors.teal,
        //backgroundColor: Colors.teal,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _isBreathing && _animation != null
                ? AnimatedBuilder(
                  animation: _animation!,
                  builder: (context, child) {
                    return Container(
                      width: _animation!.value,
                      height: _animation!.value,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.tealAccent,
                      ),
                    );
                  },
                )
                : Container(
                  width: 100,
                  height: 100,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.tealAccent,
                  ),
                ),
            const SizedBox(height: 40),
            Text(
              _isBreathing ? currentPhase : "Ready?",
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Color.fromARGB(255, 8, 8, 8),
              ),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: _isBreathing ? _stopBreathing : _startBreathing,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 11, 11, 11),
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 15,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: Text(
                _isBreathing ? "Stop" : "Start Breathing",
                style: const TextStyle(fontSize: 18, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

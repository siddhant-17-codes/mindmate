// animated_score_display.dart
import 'package:flutter/material.dart';

class AnimatedScoreDisplay extends StatefulWidget {
  final int score;
  final int maxScore;

  const AnimatedScoreDisplay({
    required this.score,
    required this.maxScore,
    super.key,
  });

  @override
  AnimatedScoreDisplayState createState() => AnimatedScoreDisplayState();
}

class AnimatedScoreDisplayState extends State<AnimatedScoreDisplay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<int> _scoreAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _scoreAnimation = IntTween(begin: 0, end: widget.score).animate(_controller)
      ..addListener(() => setState(() {}));
    _controller.forward();
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      "Score: ${_scoreAnimation.value}",
      style: TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.bold,
        color: Colors.deepPurple,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

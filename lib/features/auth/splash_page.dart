import 'package:flutter/material.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_logo.dart';
import '../../ui/mm_themed.dart';

/// Shown between launch and the first auth event: the moon rises out of the
/// valley, then the name appears. AuthController moves on from here.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rise = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _rise.value = 1;
    } else if (!_rise.isAnimating && _rise.value == 0) {
      _rise.forward();
    }
  }

  @override
  void dispose() {
    _rise.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MmThemed(
      child: Builder(
        builder: (context) {
          final c = MmColors.of(context);
          return Scaffold(
            body: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [c.skyTop, c.ground],
                ),
              ),
              child: Center(
                child: AnimatedBuilder(
                  animation: _rise,
                  builder: (context, _) {
                    final t = _rise.value;
                    final name = ((t - 0.6) / 0.4).clamp(0.0, 1.0);
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        MmLogo(size: 140, rise: t),
                        const SizedBox(height: 20),
                        Opacity(
                          opacity: name,
                          child: Transform.translate(
                            offset: Offset(0, (1 - name) * 8),
                            child: Text(
                              'MindMate',
                              style: TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontWeight: FontWeight.w800,
                                fontSize: 30,
                                letterSpacing: -0.3,
                                color: c.text,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

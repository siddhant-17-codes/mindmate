import 'package:flutter/material.dart';

import '../../app/nav.dart';
import '../../app/theme/mm_colors.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_logo.dart';
import '../../ui/mm_themed.dart';
import '../../ui/sky_header.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return MmThemed(
      child: Builder(
        builder: (context) {
          final c = MmColors.of(context);
          final text = Theme.of(context).textTheme;
          final height = MediaQuery.sizeOf(context).height;
          return Scaffold(
            body: Column(
              children: [
                SkyHeader(
                  height: height * 0.38,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [ThemeSwitch()],
                      ),
                      const Spacer(),
                      const Center(child: MmLogo(size: 116)),
                      const Spacer(),
                    ],
                  ),
                ),
                Expanded(
                  child: SafeArea(
                    top: false,
                    child: LayoutBuilder(
                      builder: (context, box) => SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: box.maxHeight - 28,
                          ),
                          child: IntrinsicHeight(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                  const MmBrand(size: 28),
                                  const SizedBox(height: 16),
                                  Text(
                                    'A calm place for your mind.',
                                    style: text.headlineMedium,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Check in each day, notice your patterns, and talk '
                                    'to Irene when you need to.',
                                    style: TextStyle(
                                      color: c.muted,
                                      fontSize: 15,
                                      height: 1.45,
                                    ),
                                  ),
                                  const Spacer(),
                                  MmButton.primary(
                                    label: 'Get started',
                                    onPressed: () => Nav.push('/sign-up'),
                                  ),
                                  const SizedBox(height: 12),
                                  MmButton.secondary(
                                    label: 'I already have an account',
                                    onPressed: () => Nav.push('/log-in'),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Irene is an AI companion, not a person. MindMate '
                                    'does not replace professional care.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: c.faint, fontSize: 12),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

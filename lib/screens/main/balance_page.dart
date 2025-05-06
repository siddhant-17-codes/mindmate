import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mindmate/services/size_config.dart';
import 'package:mindmate/utils/shadow_box.dart';

import 'package:mindmate/screens/balance/breathing_exercise_page.dart';
import 'package:mindmate/screens/balance/yoga_page.dart';
import 'package:mindmate/screens/balance/self_care_page.dart';
import 'package:mindmate/screens/balance/music_podcast_page.dart';
import 'package:mindmate/screens/balance/journaling_page.dart';
import 'package:mindmate/screens/balance/meditation_page.dart';

class BalancePage extends StatelessWidget {
  const BalancePage({super.key});

  @override
  Widget build(BuildContext context) {
    SizeConfig().init(context);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(SizeConfig.safeVertical! * 0.17),
        child: AppBar(
          backgroundColor: Colors.transparent,
          //automaticallyImplyLeading: false,
          elevation: 0,
          flexibleSpace: Stack(
            alignment: Alignment.center,
            children: [
              Image.asset(
                'assets/memphis.png',
                fit: BoxFit.cover,
                width: double.infinity,
              ),
              Padding(
                padding: EdgeInsets.only(
                  left: SizeConfig.safeHorizontal! * 0.07,
                ),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: SvgPicture.asset(
                    'assets/text/maintain-balance.svg',
                    fit: BoxFit.contain,
                    width: SizeConfig.safeHorizontal! * 0.8,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(height: SizeConfig.safeVertical! * 0.04),
            _buildFeatureRow(
              context,
              'assets/elements/lungs.svg',
              "Breathing\nExercise",
              'assets/elements/yoga.svg',
              "Yoga",
            ),
            /* SizedBox(height: SizeConfig.safeVertical! * 0.03),
            _buildSingleFeatureCard(
              context,
              'assets/elements/lotus.svg',
              "Self-Care",
            ), */
            SizedBox(height: SizeConfig.safeVertical! * 0.03),
            _buildFeatureRow(
              context,
              'assets/elements/lotus.svg',
              "Self-Care",
              'assets/elements/music.svg',
              "Music &\nPodcasts",
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.03),
            _buildFeatureRow(
              context,
              'assets/elements/journal.svg',
              "Journaling",
              'assets/elements/meditation.svg',
              "Meditation",
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureRow(
    BuildContext context,
    String asset1,
    String label1,
    String asset2,
    String label2,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildFeatureCard(context, asset1, label1),
        _buildFeatureCard(context, asset2, label2),
      ],
    );
  }

  /* Widget _buildSingleFeatureCard(
    BuildContext context,
    String asset,
    String label,
  ) {
    return Center(child: _buildFeatureCard(context, asset, label));
  } */

  Widget _buildFeatureCard(BuildContext context, String asset, String label) {
    return ShadowBox(
      ht: SizeConfig.safeVertical! * 0.18,
      wd: SizeConfig.safeVertical! * 0.18,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              asset,
              fit: BoxFit.contain,
              height: SizeConfig.safeVertical! * 0.08,
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.01),
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleMedium!.copyWith(fontFamily: 'JekoBlack'),
            ),
          ],
        ),
      ),
      onClicked: () {
        if (label == "Breathing\nExercise") {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const BreathingExercisePage(),
            ),
          );
        } else if (label == "Yoga") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const YogaPage()),
          );
        } else if (label == "Self-Care") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const SelfCarePage()),
          );
        } else if (label == "Music &\nPodcasts") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const MusicPodcastPage()),
          );
        } else if (label == "Journaling") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const JournalingPage()),
          );
        } else if (label == "Meditation") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const MeditationPage()),
          );
        }
      },
    );
  }
}

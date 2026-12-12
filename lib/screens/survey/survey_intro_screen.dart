import 'package:mindmate/app/nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mindmate/services/custom_colors.dart';
import 'package:mindmate/services/size_config.dart';
import 'package:mindmate/utils/rounded_button.dart';

class SurveyIntroScreen extends StatelessWidget {
  const SurveyIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    SizeConfig().init(context);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Stack(
              children: [
                Image.asset(
                  'assets/memphis.png',
                  fit: BoxFit.contain,
                  width: double.infinity,
                ),
                Positioned(
                  left: SizeConfig.safeHorizontal! * 0.01,
                  top: SizeConfig.safeVertical! * 0.005,
                  child: const BackButton(color: Colors.black),
                ),
                Center(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: SizeConfig.safeVertical! * 0.15,
                    ),
                    child: SvgPicture.asset(
                      'assets/elements/smile.svg',
                      height: SizeConfig.safeVertical! * 0.25,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.05),
            Padding(
              padding: EdgeInsets.only(left: SizeConfig.safeHorizontal! * 0.07),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Mental Health Assessment',
                  style:
                      Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.black,
                        fontFamily: 'JekoBold',
                        fontWeight: FontWeight.bold,
                      ) ??
                      const TextStyle(
                        fontSize: 24,
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.01),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: SizeConfig.safeHorizontal! * 0.07,
              ),
              child: Text(
                'Let’s quickly take this personal health questionnaire before we get started!',
                style:
                    Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: CustomColors.appLightGrey,
                      fontFamily: 'JekoBold',
                    ) ??
                    const TextStyle(fontSize: 16, color: Colors.grey),
                textAlign: TextAlign.start,
              ),
            ),
            const Spacer(),
            RoundedButton(
              text: 'Continue',
              bgColor: CustomColors.appGreen,
              onClicked: () {
                Nav.push('/survey-screen');
              },
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.05),
          ],
        ),
      ),
    );
  }
}

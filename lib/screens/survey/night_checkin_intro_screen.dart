import 'package:mindmate/app/nav.dart';
import 'package:mindmate/constants/constants.dart';
import 'package:mindmate/services/custom_colors.dart';
import 'package:mindmate/services/size_config.dart';
import 'package:mindmate/utils/rounded_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class NightCheckinIntroScreen extends StatelessWidget {
  const NightCheckinIntroScreen({super.key});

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
                Image.asset('assets/memphis.png', fit: BoxFit.contain),
                Positioned(
                  left: SizeConfig.safeHorizontal! * 0.01,
                  top: SizeConfig.safeVertical! * 0.005,
                  child: const BackButton(color: Colors.black),
                ),
                Center(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: SizeConfig.safeVertical! * 0.1,
                    ),
                    child: SvgPicture.asset(
                      'assets/elements/moon.svg',
                      fit: BoxFit.contain,
                      height: SizeConfig.safeVertical! * 0.2,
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
                  'Night Check-In',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.black,
                    fontFamily: 'JekoBold',
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.02),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: SizeConfig.safeHorizontal! * 0.07,
              ),
              child: Text(
                nightIntroText,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: const Color.fromRGBO(158, 158, 158, 1), // Light grey
                  fontFamily: 'JekoBold',
                ),
                textAlign: TextAlign.start,
              ),
            ),
            const Spacer(),
            RoundedButton(
              text: 'Continue',
              bgColor: CustomColors.appGreen,
              onClicked: () {
                Nav.push("/night-checkin");
              },
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.05),
          ],
        ),
      ),
    );
  }
}

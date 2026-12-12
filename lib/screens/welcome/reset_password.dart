import 'package:mindmate/app/nav.dart';
import 'package:mindmate/constants/constants.dart';
import 'package:mindmate/services/custom_colors.dart';
import 'package:mindmate/services/size_config.dart';
import 'package:mindmate/utils/rounded_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ResetPassword extends StatelessWidget {
  const ResetPassword({super.key});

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
                Center(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: SizeConfig.safeVertical! * 0.2,
                    ),
                    child: SvgPicture.asset(
                      'assets/elements/Key.svg',
                      fit: BoxFit.contain,
                      height: SizeConfig.safeVertical! * 0.25,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.05),
            Text(
              'Check your email',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Colors.black,
                fontFamily: 'JekoBold',
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.02),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: SizeConfig.safeHorizontal! * 0.1,
              ),
              child: Text(
                resetPasswordSubtitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: CustomColors.appLightGrey,
                  fontFamily: 'JekoBold',
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const Spacer(),
            RoundedButton(
              text: 'Continue',
              bgColor: CustomColors.appGreen,
              onClicked: () => Nav.push("/log-in"),
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.05),
          ],
        ),
      ),
    );
  }
}

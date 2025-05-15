import 'package:mindmate/constants/constants.dart';
import 'package:mindmate/controllers/onboarding_controller.dart';
import 'package:mindmate/services/size_config.dart';
import 'package:mindmate/utils/shadow_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

class OnBoarding extends GetView<OnboardingController> {
  const OnBoarding({super.key});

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
          //leading: const BackButton(color: Colors.black),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () {
              Get.offAllNamed('/main-page');
            },
          ),

          elevation: 0,
          centerTitle: true,
          flexibleSpace: Stack(
            alignment: Alignment.center,
            children: [
              Image.asset(
                'assets/memphis.png',
                fit: BoxFit.cover,
                width: double.infinity,
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: SvgPicture.asset(
                  'assets/text/get-started.svg',
                  fit: BoxFit.contain,
                  width: SizeConfig.safeHorizontal! * 0.6,
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.of(context).viewInsets.bottom,
                    ),
                    child: Column(
                      children: [
                        SizedBox(height: SizeConfig.safeVertical! * .06),
                        Center(
                          child: ShadowBox(
                            ht: SizeConfig.safeVertical! * .28,
                            wd: SizeConfig.safeHorizontal! * .75,
                            onClicked: () => Get.toNamed("/personal-details"),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SvgPicture.asset(
                                  'assets/elements/user.svg',
                                  fit: BoxFit.contain,
                                  height: SizeConfig.safeVertical! * .05,
                                ),
                                SizedBox(
                                  height: SizeConfig.safeVertical! * .03,
                                ),
                                Text(
                                  shareTitle,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall!
                                      .copyWith(fontFamily: 'JekoBlack'),
                                ),
                                SizedBox(
                                  height: SizeConfig.safeVertical! * .001,
                                ),
                                Text(
                                  shareSubtitle,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium!.copyWith(
                                    fontFamily: 'JekoBold',
                                    color: const Color.fromARGB(
                                      102,
                                      124,
                                      124,
                                      124,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: SizeConfig.safeVertical! * .06),
                        Center(
                          child: ShadowBox(
                            ht: SizeConfig.safeVertical! * .28,
                            wd: SizeConfig.safeHorizontal! * .75,
                            onClicked: () => Get.toNamed("/anonymous"),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SvgPicture.asset(
                                  'assets/elements/anonymous.svg',
                                  fit: BoxFit.contain,
                                  height: SizeConfig.safeVertical! * 0.11,
                                ),
                                SizedBox(
                                  height: SizeConfig.safeVertical! * .02,
                                ),
                                Text(
                                  anoy,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall!
                                      .copyWith(fontFamily: 'JekoBlack'),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

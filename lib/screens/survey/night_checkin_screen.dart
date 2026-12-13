import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:step_progress_indicator/step_progress_indicator.dart';
import 'package:mindmate/controllers/survey_controller.dart';
import 'package:mindmate/services/custom_colors.dart';
import 'package:mindmate/services/size_config.dart';
import 'package:mindmate/utils/rounded_button.dart';
import 'package:mindmate/utils/question_screen.dart';

class NightCheckInScreen extends ConsumerWidget {
  const NightCheckInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(surveyControllerProvider);
    SizeConfig().init(context);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        elevation: 0,
        toolbarHeight: SizeConfig.safeVertical! * 0.12,
        flexibleSpace: SafeArea(
          child: Center(
            child: Builder(builder: (_) => StepProgressIndicator(
                totalSteps: 6,
                currentStep: controller.nightProgressNum,
                size: SizeConfig.safeVertical! * 0.02,
                padding: 4,
                selectedColor: Colors.black,
                unselectedColor: CustomColors.appLightGrey,
                roundedEdges: const Radius.circular(10),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Builder(builder: (_) => QuestionScreen(
                child0: SvgPicture.asset(
                  'assets/elements/object-${controller.nightProgressNum}-0.svg',
                  fit: BoxFit.contain,
                  height: SizeConfig.safeVertical! * 0.11,
                ),
                child1: SvgPicture.asset(
                  'assets/elements/object-${controller.nightProgressNum}-1.svg',
                  fit: BoxFit.contain,
                  height: SizeConfig.safeVertical! * 0.11,
                ),
                child2: SvgPicture.asset(
                  'assets/elements/object-${controller.nightProgressNum}-2.svg',
                  fit: BoxFit.contain,
                  height: SizeConfig.safeVertical! * 0.11,
                ),
                child3: SvgPicture.asset(
                  'assets/elements/object-${controller.nightProgressNum}-3.svg',
                  fit: BoxFit.contain,
                  height: SizeConfig.safeVertical! * 0.11,
                ),
                svgPath:
                    'assets/text/night-question-${controller.nightProgressNum}.svg',
                onTap0: () => controller.selectCard(0),
                onTap1: () => controller.selectCard(1),
                onTap2: () => controller.selectCard(2),
                onTap3: () => controller.selectCard(3),
              ),
            ),
            const Spacer(),
            RoundedButton(
              bgColor: Colors.black,
              text: 'Submit',
              onClicked: controller.updateNightProgressNumber,
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.05),
          ],
        ),
      ),
    );
  }
}

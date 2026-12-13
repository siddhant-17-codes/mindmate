import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:step_progress_indicator/step_progress_indicator.dart';
import 'package:mindmate/controllers/survey_controller.dart';
import 'package:mindmate/services/custom_colors.dart';
import 'package:mindmate/services/size_config.dart';
import 'package:mindmate/utils/question_screen.dart';
import 'package:mindmate/utils/rounded_button.dart';

class SurveyScreen extends ConsumerWidget {
  const SurveyScreen({super.key});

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
                totalSteps: 9,
                currentStep: controller.progressNum,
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
                child0: Text(
                  'Not\nat all',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.black,
                    fontFamily: 'JekoBlack',
                  ),
                  textAlign: TextAlign.center,
                ),
                child1: Text(
                  'On\nSeveral\ndays',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.black,
                    fontFamily: 'JekoBlack',
                  ),
                  textAlign: TextAlign.center,
                ),
                child2: Text(
                  'More\nthan half\nthe days',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.black,
                    fontFamily: 'JekoBlack',
                  ),
                  textAlign: TextAlign.center,
                ),
                child3: Text(
                  'Nearly\nevery day',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.black,
                    fontFamily: 'JekoBlack',
                  ),
                  textAlign: TextAlign.center,
                ),
                svgPath: 'assets/text/question-${controller.progressNum}.svg',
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
              onClicked: () => controller.updateProgressNumber(),
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.05),
          ],
        ),
      ),
    );
  }
}

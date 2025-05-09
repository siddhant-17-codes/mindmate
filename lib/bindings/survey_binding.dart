import 'package:mindmate/controllers/survey_controller.dart';
import 'package:get/get.dart';

class SurveyBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<SurveyController>(SurveyController());
  }
}

/* import 'package:get/get.dart';
import '../controllers/survey_controller.dart';
import '../controllers/night_checkin_controller.dart';

class SurveyBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SurveyController>(() => SurveyController());
    Get.lazyPut<NightCheckinController>(() => NightCheckinController());
  }
}
 */

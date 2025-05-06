import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

class SurveyController extends GetxController {
  static SurveyController get to => Get.find();
  final FirebaseAuth auth = FirebaseAuth.instance;

  final _progressNum = 1.obs;
  get progressNum => _progressNum.value;
  set progressNum(value) => _progressNum.value = value;

  final _nightProgressNum = 1.obs;
  get nightProgressNum => _nightProgressNum.value;
  set nightProgressNum(value) => _nightProgressNum.value = value;

  final _isCard0Selected = false.obs;
  get isCard0Selected => _isCard0Selected.value;
  set isCard0Selected(value) => _isCard0Selected.value = value;

  final _isCard1Selected = false.obs;
  get isCard1Selected => _isCard1Selected.value;
  set isCard1Selected(value) => _isCard1Selected.value = value;

  final _isCard2Selected = false.obs;
  get isCard2Selected => _isCard2Selected.value;
  set isCard2Selected(value) => _isCard2Selected.value = value;

  final _isCard3Selected = false.obs;
  get isCard3Selected => _isCard3Selected.value;
  set isCard3Selected(value) => _isCard3Selected.value = value;

  void turnOffAllSelections() {
    isCard0Selected = false;
    isCard1Selected = false;
    isCard2Selected = false;
    isCard3Selected = false;
  }

  void selectCard(int cardIndex) {
    turnOffAllSelections();
    switch (cardIndex) {
      case 0:
        isCard0Selected = true;
        break;
      case 1:
        isCard1Selected = true;
        break;
      case 2:
        isCard2Selected = true;
        break;
      case 3:
        isCard3Selected = true;
        break;
    }
  }

  void updateProgressNumber() {
    if (isCard0Selected ||
        isCard1Selected ||
        isCard2Selected ||
        isCard3Selected) {
      if (progressNum == 9) {
        //Get.offAllNamed('/priority-task')?.then((_) {
        Get.offAllNamed('/night-checkin-intro')?.then((_) {
          Get.toNamed('/night-checkin');
        });
      } else {
        progressNum += 1;
        turnOffAllSelections();
      }
    }
  }

  void updateNightProgressNumber() {
    if (isCard0Selected ||
        isCard1Selected ||
        isCard2Selected ||
        isCard3Selected) {
      if (nightProgressNum == 6) {
        //Get.offAllNamed('/priority-task', arguments: auth.currentUser);
        Get.offAllNamed('/priority-task')?.then((_) {
          Get.toNamed('/home-page', arguments: auth.currentUser);
        });
      } else {
        nightProgressNum += 1;
        turnOffAllSelections();
      }
    }
  }
}

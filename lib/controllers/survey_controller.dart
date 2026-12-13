import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate/app/nav.dart';

final surveyControllerProvider = ChangeNotifierProvider<SurveyController>(
  (ref) => SurveyController(),
);

/// Progress and the selected answer of the two questionnaires.
class SurveyController extends ChangeNotifier {
  int _progressNum = 1;
  int get progressNum => _progressNum;
  set progressNum(int value) {
    _progressNum = value;
    notifyListeners();
  }

  int _nightProgressNum = 1;
  int get nightProgressNum => _nightProgressNum;
  set nightProgressNum(int value) {
    _nightProgressNum = value;
    notifyListeners();
  }

  /// Which of the four answers is selected, if any.
  int? _selected;
  int? get selected => _selected;
  bool isSelected(int card) => _selected == card;

  void turnOffAllSelections() {
    _selected = null;
    notifyListeners();
  }

  void selectCard(int cardIndex) {
    _selected = cardIndex;
    notifyListeners();
  }

  void updateProgressNumber() {
    if (_selected != null) {
      if (progressNum == 9) {
        Nav.clearTo('/survey', extra: {'showThankYou': true});
      } else {
        progressNum += 1;
        turnOffAllSelections();
      }
    }
  }

  void updateNightProgressNumber() {
    if (_selected != null) {
      if (nightProgressNum == 6) {
        //Nav.clearTo('/priority-task', extra: auth.currentUser);
        Nav.clearTo('/survey', extra: {'showThankYou': true});
      } else {
        nightProgressNum += 1;
        turnOffAllSelections();
      }
    }
  }
}

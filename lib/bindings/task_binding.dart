import 'package:mindmate/controllers/task_controller.dart';
import 'package:get/get.dart';

class TaskListBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<TaskListController>(TaskListController());
  }
}

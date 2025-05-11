import 'package:get/get.dart';
import 'package:mindmate/controllers/chat_controller.dart';

class ChatBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ChatController());
  }
}
//This is chat binding file
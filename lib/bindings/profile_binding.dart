import 'package:mindmate/controllers/profile_controller.dart';
import 'package:get/get.dart';

class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    // Lazy: created when the profile screen first needs it, after sign-in.
    Get.lazyPut<ProfileController>(() => ProfileController(), fenix: true);
  }
}

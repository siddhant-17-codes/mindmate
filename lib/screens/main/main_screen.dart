// import 'package:mindmate/controllers/main_screen_controller.dart';
// import 'package:mindmate/services/size_config.dart';
// import 'package:mindmate/utils/bottom_bar_widget.dart';
// import 'package:mindmate/screens/main/balance_page.dart';
// import 'package:mindmate/screens/main/home_page.dart';
// import 'package:mindmate/screens/main/profile_page.dart';
// import 'package:mindmate/screens/main/specialist_page.dart';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';

// class MainScreen extends GetView<MainScreenController> {
//   MainScreen({super.key});

//   final pages = <Widget>[
//     HomePage(),
//     BalancePage(),
//     SpecialistPage(),
//     ProfilePage(user: Get.arguments),
//   ];

//   @override
//   Widget build(BuildContext context) {
//     SizeConfig().init(context);
//     return Obx(
//       () => Scaffold(
//         extendBody: true,
//         body: pages[controller.tabIndex],
//         bottomNavigationBar: BottomBarWidget(
//           index: controller.tabIndex,
//           onChangedTab: controller.changeTabIndex,
//         ),
//         floatingActionButton: FloatingActionButton(
//           child: Icon(Icons.chat_bubble),
//           onPressed: () {},
//         ),
//         floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
//       ),
//     );
//   }
// }

//import 'package:carousel_slider/carousel_slider.dart';
import 'package:mindmate/controllers/home_controller.dart';
import 'package:mindmate/services/size_config.dart';
//import 'package:mindmate/utils/shadow_box.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
//import 'package:url_launcher/url_launcher.dart';

import '../../services/custom_colors.dart';

class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    String firstName =
        FirebaseAuth.instance.currentUser?.displayName?.split(" ")[0] ??
        'Buddy';

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: NestedScrollView(
        headerSliverBuilder:
            (context, innerBoxIsScrolled) => [
              SliverAppBar(
                toolbarHeight: SizeConfig.safeVertical! * 0.15,
                backgroundColor: Colors.transparent,
                elevation: 0,
                centerTitle: true,
                flexibleSpace: Container(
                  decoration: const BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage('assets/memphis.png'),
                      fit: BoxFit.fill,
                    ),
                  ),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: SizeConfig.safeHorizontal! * 0.05,
                        top: SizeConfig.safeVertical! * 0.1,
                      ),
                      child: Text(
                        'Hello, ${firstName[0].toUpperCase() + firstName.substring(1)}!',
                        style: Theme.of(
                          context,
                        ).textTheme.headlineMedium!.copyWith(
                          color: Colors.black,
                          fontFamily: 'JekoBold',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
        body: SingleChildScrollView(
          child: SafeArea(
            child: Column(
              children: [
                Transform(
                  transform: Matrix4.translationValues(
                    0.0,
                    SizeConfig.safeVertical! * -0.03,
                    0.0,
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: SizeConfig.safeHorizontal! * 0.05,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: [
                          BoxShadow(
                            color: const Color.fromRGBO(124, 124, 124, 0.28),
                            spreadRadius: 1,
                            blurRadius: 2,
                            offset: const Offset(0, 0),
                          ),
                        ],
                      ),
                      padding: EdgeInsets.all(
                        SizeConfig.safeHorizontal! * 0.02,
                      ),
                      child: Column(
                        children: [
                          SvgPicture.asset(
                            "assets/elements/quote.svg",
                            fit: BoxFit.contain,
                            height: SizeConfig.safeVertical! * 0.02,
                          ),
                          Obx(
                            () => Text(
                              controller.quote.value,
                              style: Theme.of(
                                context,
                              ).textTheme.bodyMedium!.copyWith(
                                fontFamily: 'JekoBold',
                                color: Colors.black,
                                fontSize: SizeConfig.safeVertical! * 0.02,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(height: SizeConfig.safeVertical! * 0.02),
                Padding(
                  padding: EdgeInsets.only(
                    left: SizeConfig.safeHorizontal! * 0.05,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Today's top priority",
                      style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                        color: CustomColors.appLightGrey,
                        fontFamily: 'JekoBold',
                      ),
                    ),
                  ),
                ),
                SizedBox(height: SizeConfig.safeVertical! * 0.02),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: SizeConfig.safeHorizontal! * 0.05,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                          color: const Color.fromRGBO(124, 124, 124, 0.28),
                          spreadRadius: 1,
                          blurRadius: 2,
                          offset: const Offset(0, 0),
                        ),
                      ],
                    ),
                    padding: EdgeInsets.all(SizeConfig.safeHorizontal! * 0.02),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.asset(
                          "assets/elements/goals.svg",
                          fit: BoxFit.contain,
                          height: SizeConfig.safeVertical! * 0.04,
                        ),
                        SizedBox(width: SizeConfig.safeHorizontal! * 0.01),
                        Expanded(
                          child: Text(
                            GetStorage().read("taskText")?.trim() ??
                                'Achieve all your goals!',
                            textAlign: TextAlign.center,
                            style: Theme.of(
                              context,
                            ).textTheme.bodyMedium!.copyWith(
                              fontFamily: 'JekoBold',
                              color: Colors.black,
                              fontSize: SizeConfig.safeVertical! * 0.02,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: SizeConfig.safeVertical! * 0.05),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

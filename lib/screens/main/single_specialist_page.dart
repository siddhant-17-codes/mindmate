/* import 'package:mindmate/controllers/specialist_controller.dart';
import 'package:mindmate/services/custom_colors.dart';
import 'package:mindmate/services/size_config.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:getwidget/getwidget.dart';
import 'package:url_launcher/url_launcher.dart';

class SingleSpecialist extends GetView<SpecialistController> {
  const SingleSpecialist({super.key});

  @override
  Widget build(BuildContext context) {
    SizeConfig().init(context);
    int index = Get.arguments;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Stack(
                children: [
                  Image.asset('assets/memphis.png', fit: BoxFit.contain),
                  Positioned(
                    left: SizeConfig.safeHorizontal! * 0.01,
                    top: SizeConfig.safeVertical! * 0.005,
                    child: const BackButton(color: Colors.black),
                  ),
                  Positioned(
                    right: SizeConfig.safeHorizontal! * 0.03,
                    top: SizeConfig.safeVertical! * 0.005,
                    child: IconButton(
                      iconSize: 30,
                      icon: const Icon(Icons.phone, color: Colors.black),
                      onPressed: () async {
                        final tel =
                            controller.specialistList[index].officeNumber ??
                            '9876543210';
                        try {
                          await launchUrl(Uri.parse('tel:$tel'));
                        } catch (e) {
                          debugPrint(e.toString());
                        }
                      },
                    ),
                  ),
                  Center(
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: SizeConfig.safeVertical! * 0.1,
                      ),
                      child: GFAvatar(
                        backgroundImage: NetworkImage(
                          controller.specialistList[index].userimage ??
                              'https://via.placeholder.com/150',
                        ),
                        shape: GFAvatarShape.standard,
                        radius: SizeConfig.safeHorizontal! * 0.2,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: SizeConfig.safeVertical! * 0.015),
              Text(
                '${controller.specialistList[index].name?.split('-')[0] ?? ''} ${controller.specialistList[index].surname ?? ''}',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.black,
                  fontFamily: 'JekoBold',
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: SizeConfig.safeVertical! * 0.005),
              Text(
                controller.specialistList[index].professionalTitles?[0] ?? '',
                style: Theme.of(context).textTheme.titleLarge!.copyWith(
                  color: CustomColors.appGreen,
                  fontFamily: 'JekoBold',
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: SizeConfig.safeVertical! * 0.03),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: SizeConfig.safeHorizontal! * 0.05,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.location_on,
                      size: 30,
                      color: CustomColors.appLightGrey,
                    ),
                    Obx(
                      () => Center(
                        child: Text(
                          '${controller.specialistList[index].suburb ?? ''}, ${controller.specialistList[index].province ?? ''}',
                          style: Theme.of(
                            context,
                          ).textTheme.bodyMedium?.copyWith(
                            color: CustomColors.appLightGrey,
                            fontFamily: 'JekoBlack',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: SizeConfig.safeVertical! * 0.02),
              _buildSection(
                context,
                title:
                    controller.specialistList[index].ageGroups == null
                        ? ''
                        : 'Category : ',
                children:
                    controller.specialistList[index].ageGroups == null
                        ? []
                        : controller.specialistList[index].ageGroups!
                            .map((age) => _buildChip(context, age))
                            .toList(),
              ),
              _buildSection(
                context,
                title:
                    controller.specialistList[index].bio == null
                        ? ''
                        : 'Personal Information : ',
                children: [
                  Obx(
                    () => Text(
                      controller.specialistList[index].bio ?? '',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: CustomColors.appLightGrey,
                        fontFamily: 'JekoBold',
                      ),
                    ),
                  ),
                ],
              ),
              _buildSection(
                context,
                title:
                    controller.specialistList[index].services == null
                        ? ''
                        : 'Specialized in : ',
                children:
                    controller.specialistList[index].services == null
                        ? []
                        : controller.specialistList[index].services!
                            .map((service) => _buildChip(context, service))
                            .toList(),
              ),
              _buildSection(
                context,
                title:
                    controller.specialistList[index].languages == null
                        ? ''
                        : 'Languages known : ',
                children:
                    controller.specialistList[index].languages == null
                        ? []
                        : controller.specialistList[index].languages!
                            .map((lang) => _buildChip(context, lang))
                            .toList(),
              ),
              SizedBox(height: SizeConfig.safeVertical! * 0.04),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChip(BuildContext context, String txt) {
    return Chip(
      label: Text(
        txt,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Colors.white,
          fontFamily: 'JekoBold',
        ),
      ),
      backgroundColor: CustomColors.appGreen,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      shadowColor: const Color.fromRGBO(124, 124, 124, 0.4),
      elevation: 5.0,
      padding: EdgeInsets.symmetric(
        vertical: SizeConfig.safeVertical! * .012,
        horizontal: SizeConfig.safeHorizontal! * .02,
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required List<Widget> children,
  }) {
    if (title.isEmpty && children.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: SizeConfig.safeHorizontal! * .06,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty)
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.black,
                fontFamily: 'JekoBlack',
              ),
            ),
          if (children.isNotEmpty)
            SizedBox(height: SizeConfig.safeVertical! * 0.01),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: SizeConfig.safeHorizontal! * 0.018,
            runSpacing: SizeConfig.safeVertical! * 0.003,
            children: children,
          ),
          SizedBox(height: SizeConfig.safeVertical! * 0.02),
        ],
      ),
    );
  }
}
 */

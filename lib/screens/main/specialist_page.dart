/* import 'package:mindmate/constants/constants.dart';
import 'package:mindmate/controllers/specialist_controller.dart';
import 'package:mindmate/services/custom_colors.dart';
import 'package:mindmate/services/size_config.dart';
import 'package:mindmate/screens/main/single_specialist_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:getwidget/getwidget.dart';

class SpecialistPage extends GetView<SpecialistController> {
  const SpecialistPage({super.key});

  @override
  Widget build(BuildContext context) {
    SizeConfig().init(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: Colors.white,
        body: NestedScrollView(
          headerSliverBuilder:
              (context, innerBoxIsScrolled) => [
                SliverAppBar(
                  toolbarHeight: SizeConfig.safeVertical! * 0.2,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  actions: [
                    Padding(
                      padding: EdgeInsets.only(
                        right: SizeConfig.safeHorizontal! * 0.03,
                        top: SizeConfig.safeVertical! * 0.01,
                      ),
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Icon(
                              Icons.location_on,
                              size: 30,
                              color: Colors.black,
                            ),
                            Obx(
                              () => InkWell(
                                onTap: () => _showSingleChoiceDialog(context),
                                child: Text(
                                  '${controller.selectedCity[0].toUpperCase()}${controller.selectedCity.substring(1)}',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleLarge!.copyWith(
                                    color: Colors.black,
                                    fontFamily: 'JekoBlack',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  flexibleSpace: Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.asset(
                        'assets/memphis.png',
                        fit: BoxFit.cover,
                        width: double.infinity,
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: SizeConfig.safeHorizontal! * 0.2),
                          Padding(
                            padding: EdgeInsets.only(
                              left: SizeConfig.safeHorizontal! * 0.07,
                            ),
                            child: SvgPicture.asset(
                              'assets/text/Specialists.svg',
                              fit: BoxFit.contain,
                              width: SizeConfig.safeHorizontal! * 0.6,
                            ),
                          ),
                          const Spacer(),
                          Center(
                            child: Container(
                              width: SizeConfig.safeHorizontal! * 0.8,
                              height: SizeConfig.safeVertical! * 0.05,
                              decoration: BoxDecoration(
                                color: const Color(0XFFB8F1DF),
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: TabBar(
                                tabs: const [
                                  Tab(text: 'Best Matches'),
                                  Tab(text: 'All'),
                                ],
                                labelStyle: Theme.of(context)
                                    .textTheme
                                    .titleMedium!
                                    .copyWith(fontFamily: 'JekoBlack'),
                                labelColor: Colors.black,
                                unselectedLabelColor: Colors.black,
                                unselectedLabelStyle: Theme.of(context)
                                    .textTheme
                                    .titleMedium!
                                    .copyWith(fontFamily: 'JekoBlack'),
                                indicator: BoxDecoration(
                                  boxShadow: [
                                    BoxShadow(
                                      color: Color.fromRGBO(124, 124, 124, 0.4),
                                      spreadRadius: 10,
                                      blurRadius: 60,
                                      offset: Offset(20, 10),
                                    ),
                                  ],
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                labelPadding: EdgeInsets.only(
                                  top: SizeConfig.safeVertical! * 0.005,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
          body: NotificationListener<OverscrollIndicatorNotification>(
            onNotification: (OverscrollIndicatorNotification overscroll) {
              overscroll.disallowIndicator();
              return false;
            },
            child: TabBarView(
              children: [
                _buildList(listKey: "key1", flag: false),
                _buildList(listKey: "key2", flag: true),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildList({required String listKey, required bool flag}) => Obx(
    () =>
        controller.isLoading.value
            ? const Center(child: CircularProgressIndicator())
            : ListView.builder(
              key: PageStorageKey(listKey),
              itemCount: flag ? controller.specialistList.length : 4,
              itemBuilder: (context, index) {
                final specialist = controller.specialistList[index];
                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: SizeConfig.safeHorizontal! * 0.05,
                  ),
                  child: ListTile(
                    onTap: () {
                      Get.to(() => const SingleSpecialist(), arguments: index);
                    },
                    leading: GFAvatar(
                      backgroundImage: NetworkImage(
                        specialist.userimage ??
                            'https://via.placeholder.com/150',
                      ),
                      shape: GFAvatarShape.standard,
                      size: 50,
                    ),
                    title: Text(
                      '${specialist.name ?? ''} ${specialist.surname ?? ''}',
                      style: Theme.of(context).textTheme.titleLarge!.copyWith(
                        color: Colors.black,
                        fontFamily: 'JekoBlack',
                      ),
                    ),
                    subtitle: Text(
                      specialist.professionalTitles?.isNotEmpty == true
                          ? specialist.professionalTitles![0]
                          : '',
                      style: Theme.of(context).textTheme.titleMedium!.copyWith(
                        color: CustomColors.appGreen,
                        fontFamily: 'JekoBold',
                      ),
                    ),
                  ),
                );
              },
            ),
  );

  _showSingleChoiceDialog(BuildContext context) => showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(
          'Select your city',
          style: Theme.of(context).textTheme.titleLarge!.copyWith(
            fontFamily: 'JekoBold',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children:
              cities
                  .map(
                    (city) => Obx(
                      () => RadioListTile(
                        title: Text(
                          '${city[0].toUpperCase()}${city.substring(1)}',
                          style: Theme.of(context).textTheme.titleMedium!
                              .copyWith(fontFamily: 'JekoBold'),
                        ),
                        value: city,
                        groupValue: controller.selectedCity,
                        activeColor: CustomColors.appGreen,
                        onChanged: (value) {
                          controller.updateCity(value.toString());
                          Get.back();
                        },
                      ),
                    ),
                  )
                  .toList(),
        ),
      );
    },
  );
}
 */

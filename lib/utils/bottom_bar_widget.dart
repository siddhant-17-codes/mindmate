import 'package:mindmate/services/custom_colors.dart';
import 'package:mindmate/services/size_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class BottomBarWidget extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChangedTab;

  const BottomBarWidget({
    super.key, // ✅ Converted key to a super parameter
    required this.index,
    required this.onChangedTab,
  });

  @override
  Widget build(BuildContext context) {
    SizeConfig().init(context);
    final placeholder = Opacity(
      opacity: 0,
      child: IconButton(onPressed: null, icon: Icon(Icons.no_cell)),
    );

    return BottomAppBar(
      color: Colors.white,
      elevation: 0,
      shape: CircularNotchedRectangle(),
      notchMargin: 3,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          buildTabItem(
            index: 0,
            svgIconPath: 'assets/icons/home.svg',
            title: 'Home',
            context: context,
          ),
          buildTabItem(
            index: 1,
            svgIconPath: 'assets/icons/mood.svg',
            title: 'Mood',
            context: context,
          ),
          placeholder,
          buildTabItem(
            index: 2,
            svgIconPath: 'assets/icons/specialist.svg',
            title: 'Specialists',
            context: context,
          ),
          buildTabItem(
            index: 3,
            svgIconPath: 'assets/icons/profile.svg',
            title: 'Profile',
            context: context,
          ),
        ],
      ),
    );
  }

  Widget buildTabItem({
    required int index,
    required String svgIconPath,
    required String title,
    required BuildContext context,
  }) {
    Color tabColor =
        index == this.index ? Colors.black : CustomColors.appLightGrey;

    return Expanded(
      child: InkWell(
        onTap: () => onChangedTab(index),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: SizeConfig.safeVertical! * 0.01),
            SvgPicture.asset(
              svgIconPath,
              fit: BoxFit.contain,
              height: SizeConfig.safeVertical! * 0.03,
              colorFilter: ColorFilter.mode(
                tabColor,
                BlendMode.srcIn,
              ), // ✅ Fixed colorFilter issue
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.005),
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                // ✅ Replaced bodyText2 with bodyMedium
                color: tabColor,
                fontFamily: 'JekoBold',
              ),
            ),
            SizedBox(height: SizeConfig.safeVertical! * 0.008),
          ],
        ),
      ),
    );
  }
}

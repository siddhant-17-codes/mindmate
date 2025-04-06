import 'package:mindmate/services/size_config.dart';
import 'package:flutter/material.dart';

class RoundedButton extends StatelessWidget {
  final String text;
  final Color bgColor;
  final VoidCallback onClicked;

  const RoundedButton({
    super.key, // ✅ Using super parameter
    required this.text,
    required this.bgColor,
    required this.onClicked,
  });

  @override
  Widget build(BuildContext context) {
    SizeConfig().init(context);
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor:
            bgColor, // ✅ Changed from `primary` to `backgroundColor`
        elevation: 0,
        fixedSize: Size(
          SizeConfig.safeHorizontal! * .85,
          SizeConfig.safeVertical! * .065,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(50.0),
        ),
      ),
      onPressed: onClicked,
      child: Text(
        // ✅ Moved `child` to the end
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge!.copyWith(
          // ✅ Changed from `headline6` to `titleLarge`
          color: Colors.white,
          fontFamily: 'JekoBold',
        ),
      ),
    );
  }
}

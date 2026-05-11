import 'package:flutter/material.dart';

import '../theme/radial_time_picker_theme.dart';

class CircleControl extends StatelessWidget {
  const CircleControl({super.key, required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kRtpControlFill,
      shape: const CircleBorder(),
      elevation: 0,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(
          icon,
          color: onPressed == null
              ? kRtpControlIcon.withAlpha(90)
              : kRtpControlIcon,
        ),
      ),
    );
  }
}

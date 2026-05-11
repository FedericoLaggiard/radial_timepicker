import 'package:flutter/material.dart';

import '../theme/radial_time_picker_theme.dart';

class CenterCard extends StatelessWidget {
  const CenterCard({
    super.key,
    required this.title,
    required this.time,
    required this.duration,
    required this.emptyTimeText,
  });

  final String title;
  final String time;
  final String duration;
  final String emptyTimeText;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: kRtpTextPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            time,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: time == emptyTimeText
                  ? kRtpTextSecondary
                  : kRtpSelectedArc,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (duration.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  duration,
                  style: const TextStyle(
                    color: kRtpTextSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.edit, size: 16, color: kRtpSelectedArc),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

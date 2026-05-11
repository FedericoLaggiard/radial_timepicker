import 'dart:math';

import 'package:flutter/material.dart';

const int kRtpDefaultDayStartHour = 0;
const int kRtpDefaultDayEndHour = 24;
const int kRtpMinSelectableMinutes = 30;

const double kRtpStartAngle = pi / 2;
const double kRtpSweepAngle = 2 * pi;

const double kRtpMinRingSize = 280;
const double kRtpMaxRingSize = 900;
const double kRtpOuterPadding = 44;

const int kRtpMinuteOfDayMax = 24 * 60;
const int kRtpActiveStartMinute = 6 * 60;
const int kRtpActiveEndMinute = 21 * 60;

const double kRtpOffBeforeSweep = 11 * pi / 25;
const double kRtpActiveSweep = 7 * pi / 5;
const double kRtpOffAfterSweep = 4 * pi / 25;

const List<int> kRtpLabelHours = <int>[
  0,
  3,
  6,
  7,
  8,
  9,
  10,
  11,
  12,
  13,
  14,
  15,
  16,
  17,
  18,
  19,
  20,
  21,
];

const List<Color> kRtpOccupiedPalette = <Color>[
  Color(0x3327C38A),
  Color(0x331D6CFF),
  Color(0x33A855F7),
  Color(0x33F59E0B),
];

double rtpNormalizeAngle(double angle) {
  double a = angle % (2 * pi);
  if (a < 0) a += 2 * pi;
  return a;
}

double rtpAngleForMinuteOfDay({
  required int minuteOfDay,
  required double startAngle,
}) {
  final int m = minuteOfDay.clamp(0, kRtpMinuteOfDayMax);
  final double a0 = startAngle;

  if (m <= kRtpActiveStartMinute) {
    final double t = m / kRtpActiveStartMinute;
    return a0 + t * kRtpOffBeforeSweep;
  }
  if (m <= kRtpActiveEndMinute) {
    final double t =
        (m - kRtpActiveStartMinute) /
        (kRtpActiveEndMinute - kRtpActiveStartMinute);
    return a0 + kRtpOffBeforeSweep + t * kRtpActiveSweep;
  }

  final double t =
      (m - kRtpActiveEndMinute) / (kRtpMinuteOfDayMax - kRtpActiveEndMinute);
  return a0 + kRtpOffBeforeSweep + kRtpActiveSweep + t * kRtpOffAfterSweep;
}

int rtpMinuteOfDayForAngle({
  required double angle,
  required double startAngle,
}) {
  final double a = rtpNormalizeAngle(angle);
  final double a0 = rtpNormalizeAngle(startAngle);
  final double raw = a - a0;
  final double delta = raw < 0 ? raw + 2 * pi : raw;

  if (delta <= kRtpOffBeforeSweep) {
    final double t = (delta / kRtpOffBeforeSweep).clamp(0.0, 1.0);
    return (t * kRtpActiveStartMinute).round().clamp(0, 1439);
  }
  if (delta <= kRtpOffBeforeSweep + kRtpActiveSweep) {
    final double t = ((delta - kRtpOffBeforeSweep) / kRtpActiveSweep).clamp(
      0.0,
      1.0,
    );
    return (kRtpActiveStartMinute +
            (t * (kRtpActiveEndMinute - kRtpActiveStartMinute)).round())
        .clamp(0, 1439);
  }

  final double t =
      ((delta - kRtpOffBeforeSweep - kRtpActiveSweep) / kRtpOffAfterSweep)
          .clamp(0.0, 1.0);
  return (kRtpActiveEndMinute +
          (t * (kRtpMinuteOfDayMax - kRtpActiveEndMinute)).round())
      .clamp(0, 1439);
}

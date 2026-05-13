import 'dart:math';

import 'package:flutter/material.dart';

import '../radial_time_picker_config.dart';
import '../theme/radial_time_picker_theme.dart';
import '../utils/intervals.dart';

class TimeArcPainter extends CustomPainter {
  TimeArcPainter({
    required this.occupiedSegments,
    required this.busySegments,
    required this.overlapSegments,
    required this.busyContinuesBeforeWindow,
    required this.busyContinuesAfterWindow,
    required this.selectionStart,
    required this.selectionEnd,
    required this.startAngle,
    required this.sweepAngle,
    required this.totalMinutes,
    required this.dayStartHour,
    required this.dayEndHour,
  });

  final List<ColoredMinuteInterval> occupiedSegments;
  final List<MinuteInterval> busySegments;
  final List<MinuteInterval> overlapSegments;
  final bool busyContinuesBeforeWindow;
  final bool busyContinuesAfterWindow;
  final int? selectionStart;
  final int? selectionEnd;
  final double startAngle;
  final double sweepAngle;
  final int totalMinutes;
  final int dayStartHour;
  final int dayEndHour;
  static const double _eps = 1e-6;
  static const int _step = 60;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    final double outerR = (size.shortestSide / 2) - kRtpOuterPadding;
    final double r = outerR - (kRtpRingStroke / 2);
    final Rect arcRect = Rect.fromCircle(center: c, radius: r);

    final bool fullCircle = sweepAngle.abs() >= (2 * pi) - _eps;
    final Paint base = Paint()
      ..color = kRtpRingBase
      ..style = PaintingStyle.stroke
      ..strokeWidth = kRtpRingStroke
      ..strokeCap = fullCircle ? StrokeCap.butt : StrokeCap.round;

    canvas.drawArc(arcRect, startAngle, sweepAngle, false, base);

    _drawTicks(canvas, size, c, r, outerR);
    _drawOccupiedSegments(canvas, arcRect);
    _drawOverlapHatch(canvas, arcRect);
    _drawSelection(canvas, arcRect);
  }

  void _drawTicks(Canvas canvas, Size size, Offset c, double r, double outerR) {
    final Paint hourTick = Paint()
      ..color = kRtpTickMajor
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    final double maxOuter = (size.shortestSide / 2) - 6;
    final bool fullCircle = sweepAngle.abs() >= (2 * pi) - _eps;
    for (int m = 0; m < totalMinutes; m += _step) {
      final int minuteOfDay = (dayStartHour * 60 + m).clamp(0, 1440);
      final double a = rtpAngleForMinuteOfDay(
        minuteOfDay: minuteOfDay,
        startAngle: startAngle,
      );

      final double outer = min(maxOuter, outerR + 10);
      final double inner = outer - 12;
      final Offset p1 = Offset(c.dx + inner * cos(a), c.dy + inner * sin(a));
      final Offset p2 = Offset(c.dx + outer * cos(a), c.dy + outer * sin(a));
      canvas.drawLine(p1, p2, hourTick);
    }

    if (!fullCircle) {
      final double a = startAngle + sweepAngle;
      final double outer = min(maxOuter, outerR + 10);
      final double inner = outer - 12;
      final Offset p1 = Offset(c.dx + inner * cos(a), c.dy + inner * sin(a));
      final Offset p2 = Offset(c.dx + outer * cos(a), c.dy + outer * sin(a));
      canvas.drawLine(p1, p2, hourTick);
    }
  }

  void _drawOccupiedSegments(Canvas canvas, Rect arcRect) {
    if (occupiedSegments.isNotEmpty) {
      final Paint p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = kRtpRingStroke
        ..strokeCap = StrokeCap.butt;

      for (final it in occupiedSegments) {
        final int s = (dayStartHour * 60 + it.start).clamp(0, 1440);
        final int e = (dayStartHour * 60 + it.end).clamp(0, 1440);
        final double a0 = rtpAngleForMinuteOfDay(
          minuteOfDay: s,
          startAngle: startAngle,
        );
        final double a1 = rtpAngleForMinuteOfDay(
          minuteOfDay: e,
          startAngle: startAngle,
        );
        p.color = it.color;
        canvas.drawArc(arcRect, a0, a1 - a0, false, p);
      }
      return;
    }

    final Paint p = Paint()
      ..color = kRtpBusyArc
      ..style = PaintingStyle.stroke
      ..strokeWidth = kRtpRingStroke
      ..strokeCap = StrokeCap.butt;

    for (final it in busySegments) {
      final int s = (dayStartHour * 60 + it.start).clamp(0, 1440);
      final int e = (dayStartHour * 60 + it.end).clamp(0, 1440);
      final double a0 = rtpAngleForMinuteOfDay(
        minuteOfDay: s,
        startAngle: startAngle,
      );
      final double a1 = rtpAngleForMinuteOfDay(
        minuteOfDay: e,
        startAngle: startAngle,
      );
      canvas.drawArc(arcRect, a0, a1 - a0, false, p);
    }
  }

  void _drawOverlapHatch(Canvas canvas, Rect arcRect) {
    if (overlapSegments.isEmpty) return;

    final double outerR = arcRect.width / 2 + (kRtpRingStroke / 2);
    final double innerR = arcRect.width / 2 - (kRtpRingStroke / 2);
    final Rect outerRect = Rect.fromCircle(
      center: arcRect.center,
      radius: outerR,
    );
    final Rect innerRect = Rect.fromCircle(
      center: arcRect.center,
      radius: innerR,
    );

    final Paint hatch = Paint()
      ..color = kRtpOverlapHatch
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    for (final it in overlapSegments) {
      final int s = (dayStartHour * 60 + it.start).clamp(0, 1440);
      final int e = (dayStartHour * 60 + it.end).clamp(0, 1440);
      final double a0 = rtpAngleForMinuteOfDay(
        minuteOfDay: s,
        startAngle: startAngle,
      );
      final double a1 = rtpAngleForMinuteOfDay(
        minuteOfDay: e,
        startAngle: startAngle,
      );
      final double sweep = a1 - a0;

      final Path clip = Path()
        ..addArc(outerRect, a0, sweep)
        ..arcTo(innerRect, a0 + sweep, -sweep, false)
        ..close();

      canvas.save();
      canvas.clipPath(clip);

      final Rect b = clip.getBounds();
      const double step = 12;
      final double x0 = b.left - b.height;
      final double x1 = b.right + b.height;
      for (double x = x0; x <= x1; x += step) {
        final Offset p1 = Offset(x, b.top);
        final Offset p2 = Offset(x + b.height, b.bottom);
        canvas.drawLine(p1, p2, hatch);
      }

      canvas.restore();
    }
  }

  void _drawSelection(Canvas canvas, Rect arcRect) {
    if (selectionStart == null || selectionEnd == null) return;
    final double selectionStroke = kRtpRingStroke / 3;
    final Rect selectionRect = Rect.fromCircle(
      center: arcRect.center,
      radius:
          (arcRect.width / 2) - (kRtpRingStroke / 2) + (selectionStroke / 2),
    );
    final Paint p = Paint()
      ..color = kRtpSelectedArc
      ..style = PaintingStyle.stroke
      ..strokeWidth = selectionStroke
      ..strokeCap = StrokeCap.round;

    final int s = (dayStartHour * 60 + selectionStart!).clamp(0, 1440);
    final int e = (dayStartHour * 60 + selectionEnd!).clamp(0, 1440);
    final double a0 = rtpAngleForMinuteOfDay(
      minuteOfDay: s,
      startAngle: startAngle,
    );
    final double a1 = rtpAngleForMinuteOfDay(
      minuteOfDay: e,
      startAngle: startAngle,
    );
    canvas.drawArc(selectionRect, a0, a1 - a0, false, p);
  }

  @override
  bool shouldRepaint(covariant TimeArcPainter oldDelegate) {
    return oldDelegate.selectionStart != selectionStart ||
        oldDelegate.selectionEnd != selectionEnd ||
        oldDelegate.occupiedSegments != occupiedSegments ||
        oldDelegate.busySegments != busySegments ||
        oldDelegate.overlapSegments != overlapSegments ||
        oldDelegate.busyContinuesBeforeWindow != busyContinuesBeforeWindow ||
        oldDelegate.busyContinuesAfterWindow != busyContinuesAfterWindow ||
        oldDelegate.totalMinutes != totalMinutes ||
        oldDelegate.dayStartHour != dayStartHour ||
        oldDelegate.dayEndHour != dayEndHour;
  }
}

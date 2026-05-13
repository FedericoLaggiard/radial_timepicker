import 'dart:math';

import 'package:flutter/material.dart';

import '../models/occupied_section.dart';
import '../painters/time_arc_painter.dart';
import '../radial_time_picker_config.dart';
import '../theme/radial_time_picker_theme.dart';
import '../utils/intervals.dart';
import 'center_card.dart';
import 'editable_time_arc.dart';
import 'ring_tap_layer.dart';

class TimeArcRing extends StatelessWidget {
  const TimeArcRing({
    super.key,
    required this.date,
    required this.occupiedSections,
    required this.occupiedSegments,
    required this.busySegments,
    required this.overlapSegments,
    required this.busyContinuesBeforeWindow,
    required this.busyContinuesAfterWindow,
    required this.dayStartHour,
    required this.dayEndHour,
    required this.startAngle,
    required this.sweepAngle,
    required this.totalMinutes,
    required this.selectionStart,
    required this.selectionEnd,
    required this.selectionMinStart,
    required this.selectionMaxEnd,
    required this.onTapMinute,
    required this.onDragCreateStart,
    required this.onDragCreateUpdate,
    required this.onDragCreateEnd,
    required this.onHourLabelTap,
    required this.onSelectionChanged,
    required this.onSelectionChangeEnd,
    required this.centerTitle,
    required this.centerTime,
    required this.centerDuration,
    required this.emptyTimeText,
    required this.selectionEnabled,
  });

  final DateTime date;
  final List<OccupiedSection> occupiedSections;
  final List<ColoredMinuteInterval> occupiedSegments;
  final List<MinuteInterval> busySegments;
  final List<MinuteInterval> overlapSegments;
  final bool busyContinuesBeforeWindow;
  final bool busyContinuesAfterWindow;
  final int dayStartHour;
  final int dayEndHour;
  final double startAngle;
  final double sweepAngle;
  final int totalMinutes;

  final int? selectionStart;
  final int? selectionEnd;
  final int? selectionMinStart;
  final int? selectionMaxEnd;

  final ValueChanged<int> onTapMinute;
  final ValueChanged<int>? onDragCreateStart;
  final ValueChanged<int>? onDragCreateUpdate;
  final VoidCallback? onDragCreateEnd;
  final ValueChanged<int> onHourLabelTap;
  final void Function({required int start, required int end})
  onSelectionChanged;
  final void Function({required int start, required int end})?
  onSelectionChangeEnd;

  final String centerTitle;
  final String centerTime;
  final String centerDuration;
  final String emptyTimeText;
  final bool selectionEnabled;

  static int _dayStartMinutesFromHour(int hour) => hour * 60;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double diameter = constraints.maxWidth;
        final Size ringSize = Size(diameter, diameter);
        final double ringViewportHeight = (diameter / 2) + kRtpRingStroke;

        final Widget ringLayers = SizedBox(
          width: diameter,
          height: diameter,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: true,
                  child: CustomPaint(
                    painter: TimeArcPainter(
                      occupiedSegments: occupiedSegments,
                      busySegments: busySegments,
                      overlapSegments: overlapSegments,
                      busyContinuesBeforeWindow: busyContinuesBeforeWindow,
                      busyContinuesAfterWindow: busyContinuesAfterWindow,
                      selectionStart: selectionStart,
                      selectionEnd: selectionEnd,
                      startAngle: startAngle,
                      sweepAngle: sweepAngle,
                      totalMinutes: totalMinutes,
                      dayStartHour: dayStartHour,
                      dayEndHour: dayEndHour,
                    ),
                  ),
                ),
              ),
              ..._occupiedIcons(ringSize),
              Positioned.fill(
                child: RingTapLayer(
                  onTapMinute: onTapMinute,
                  onDragCreateStart: onDragCreateStart,
                  onDragCreateUpdate: onDragCreateUpdate,
                  onDragCreateEnd: onDragCreateEnd,
                  startAngle: startAngle,
                  sweepAngle: sweepAngle,
                  dayStartHour: dayStartHour,
                  totalMinutes: totalMinutes,
                ),
              ),
              if (selectionEnabled &&
                  selectionStart != null &&
                  selectionEnd != null &&
                  selectionMinStart != null &&
                  selectionMaxEnd != null)
                Positioned.fill(
                  child: EditableTimeArc(
                    start: selectionStart!,
                    end: selectionEnd!,
                    minStart: selectionMinStart!,
                    maxEnd: selectionMaxEnd!,
                    totalMinutes: totalMinutes,
                    minDurationMinutes: kRtpMinSelectableMinutes,
                    dayStartHour: dayStartHour,
                    startAngle: startAngle,
                    sweepAngle: sweepAngle,
                    onChanged: onSelectionChanged,
                    onChangeEnd: onSelectionChangeEnd,
                  ),
                ),
              ..._hourLabels(context, ringSize),
            ],
          ),
        );

        return SizedBox(
          width: diameter,
          height: constraints.maxHeight,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: ringViewportHeight,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    minWidth: diameter,
                    maxWidth: diameter,
                    minHeight: diameter,
                    maxHeight: diameter,
                    child: ringLayers,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: ringViewportHeight,
                child: IgnorePointer(
                  ignoring: true,
                  child: Align(
                    alignment: Alignment.center,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 100),
                      child: CenterCard(
                        title: centerTitle,
                        time: centerTime,
                        duration: centerDuration,
                        emptyTimeText: emptyTimeText,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _occupiedIcons(Size size) {
    final DateTime dayStart = DateTime(date.year, date.month, date.day);
    final DateTime dayEnd = dayStart.add(const Duration(days: 1));

    final Offset c = size.center(Offset.zero);
    final double outerR = (size.shortestSide / 2) - kRtpOuterPadding;
    final double r = outerR - (kRtpRingStroke / 2) - 18;

    final List<_IconPoint> points = [];
    for (int i = 0; i < occupiedSections.length; i++) {
      final OccupiedSection s = occupiedSections[i];
      if (s.end.isBefore(dayStart) || !s.start.isBefore(dayEnd)) continue;

      final DateTime clampedStart = s.start.isBefore(dayStart)
          ? dayStart
          : s.start;
      final DateTime clampedEnd = s.end.isAfter(dayEnd) ? dayEnd : s.end;

      final int startAbs = clampedStart.hour * 60 + clampedStart.minute;
      final int endAbs = clampedEnd.hour * 60 + clampedEnd.minute;

      final int dayStartMinutes = _dayStartMinutesFromHour(dayStartHour);
      final int start = (startAbs - dayStartMinutes).clamp(0, totalMinutes);
      final int end = (endAbs - dayStartMinutes).clamp(0, totalMinutes);
      if (end <= start) continue;

      final int mid = (start + end) ~/ 2;
      final int minuteOfDay = (dayStartMinutes + mid).clamp(0, 1439);
      final double angle = rtpAngleForMinuteOfDay(
        minuteOfDay: minuteOfDay,
        startAngle: startAngle,
      );
      points.add(
        _IconPoint(
          angle: angle,
          icon: s.icon,
          color: s.color ?? kRtpOccupiedPalette[i % kRtpOccupiedPalette.length],
        ),
      );
    }

    return points.map((p) {
      final Offset pos = Offset(
        c.dx + r * cos(p.angle),
        c.dy + r * sin(p.angle),
      );

      return Positioned(
        left: pos.dx - 16,
        top: pos.dy - 16,
        width: 32,
        height: 32,
        child: IgnorePointer(
          ignoring: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: p.color,
              shape: BoxShape.circle,
              border: Border.all(color: kRtpOccupiedBorder),
            ),
            child: Center(
              child: Icon(p.icon, size: 18, color: kRtpControlIcon),
            ),
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _hourLabels(BuildContext context, Size size) {
    final Offset c = size.center(Offset.zero);
    final double outerR = (size.shortestSide / 2) - kRtpOuterPadding;
    final double maxLabelR = (size.shortestSide / 2) - 22;
    final double labelR = min(maxLabelR, outerR + 30);

    return kRtpLabelHours.map((h) {
      final double a = rtpAngleForMinuteOfDay(
        minuteOfDay: (h * 60).clamp(0, 1440),
        startAngle: startAngle,
      );
      final Offset pos = Offset(c.dx + labelR * cos(a), c.dy + labelR * sin(a));

      return Positioned(
        left: pos.dx - 18,
        top: pos.dy - 14,
        width: 36,
        height: 28,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onHourLabelTap(h),
          child: Center(
            child: Text(
              h.toString().padLeft(2, '0'),
              style: const TextStyle(
                color: kRtpTextPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      );
    }).toList();
  }
}

class _IconPoint {
  const _IconPoint({
    required this.angle,
    required this.icon,
    required this.color,
  });
  final double angle;
  final IconData icon;
  final Color color;
}

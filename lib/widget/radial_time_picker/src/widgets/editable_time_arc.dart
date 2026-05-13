import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../radial_time_picker_config.dart';
import '../theme/radial_time_picker_theme.dart';

class EditableTimeArc extends StatefulWidget {
  const EditableTimeArc({
    super.key,
    required this.start,
    required this.end,
    required this.minStart,
    required this.maxEnd,
    required this.totalMinutes,
    required this.minDurationMinutes,
    required this.dayStartHour,
    required this.startAngle,
    required this.sweepAngle,
    required this.onChanged,
    this.onChangeEnd,
    this.snapMinutes = 15,
    this.semanticsStepMinutes = 30,
  });

  final int start;
  final int end;
  final int minStart;
  final int maxEnd;
  final int totalMinutes;
  final int minDurationMinutes;
  final int dayStartHour;
  final double startAngle;
  final double sweepAngle;
  final void Function({required int start, required int end}) onChanged;
  final void Function({required int start, required int end})? onChangeEnd;
  final int snapMinutes;
  final int semanticsStepMinutes;

  @override
  State<EditableTimeArc> createState() => _EditableTimeArcState();
}

class _EditableTimeArcState extends State<EditableTimeArc> {
  _HandleDrag? _dragging;
  int? _lastStart;
  int? _lastEnd;
  int? _lastDragMinute;
  int? _lastFeedbackMinute;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final Size size = constraints.biggest;
        final Offset c = size.center(Offset.zero);
        final double outerR = (size.shortestSide / 2) - kRtpOuterPadding;
        final double selectionStroke = kRtpRingStroke / 3;
        final double r = outerR - kRtpRingStroke + (selectionStroke / 2);

        final int startMinuteOfDay = (widget.dayStartHour * 60 + widget.start)
            .clamp(0, 1439)
            .toInt();
        final int endMinuteOfDay = (widget.dayStartHour * 60 + widget.end)
            .clamp(0, 1440)
            .toInt();
        final double aStart = rtpAngleForMinuteOfDay(
          minuteOfDay: startMinuteOfDay,
          startAngle: widget.startAngle,
        );
        final double aEnd = rtpAngleForMinuteOfDay(
          minuteOfDay: endMinuteOfDay,
          startAngle: widget.startAngle,
        );

        final Offset pStart = Offset(
          c.dx + r * cos(aStart),
          c.dy + r * sin(aStart),
        );
        final Offset pEnd = Offset(c.dx + r * cos(aEnd), c.dy + r * sin(aEnd));

        return Stack(
          children: [
            Positioned(
              left: pStart.dx - kRtpHandleRadius,
              top: pStart.dy - kRtpHandleRadius,
              width: kRtpHandleRadius * 2,
              height: kRtpHandleRadius * 2,
              child: Semantics(
                label: 'Inizio',
                onIncrease: () => _nudgeStart(widget.semanticsStepMinutes),
                onDecrease: () => _nudgeStart(-widget.semanticsStepMinutes),
                child: const _Handle(),
              ),
            ),
            Positioned(
              left: pEnd.dx - kRtpHandleRadius,
              top: pEnd.dy - kRtpHandleRadius,
              width: kRtpHandleRadius * 2,
              height: kRtpHandleRadius * 2,
              child: Semantics(
                label: 'Fine',
                onIncrease: () => _nudgeEnd(widget.semanticsStepMinutes),
                onDecrease: () => _nudgeEnd(-widget.semanticsStepMinutes),
                child: const _Handle(),
              ),
            ),
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanStart: (d) {
                  final Offset p = d.localPosition;
                  final double ds = (p - pStart).distance;
                  final double de = (p - pEnd).distance;
                  final double minDist = ds < de ? ds : de;
                  const double extra = 60;
                  final double threshold = kRtpHandleRadius + extra;
                  if (minDist > threshold) {
                    _dragging = null;
                    return;
                  }
                  _dragging = ds <= de ? _HandleDrag.start : _HandleDrag.end;
                  _lastStart = widget.start;
                  _lastEnd = widget.end;
                  _lastDragMinute = _dragging == _HandleDrag.start
                      ? widget.start
                      : widget.end;
                  _lastFeedbackMinute = _dragging == _HandleDrag.start
                      ? widget.start
                      : widget.end;
                },
                onPanUpdate: (d) {
                  if (_dragging == null) return;
                  final int minuteRaw = _minuteFromPoint(
                    point: d.localPosition,
                    center: c,
                    startAngle: widget.startAngle,
                    dayStartHour: widget.dayStartHour,
                    totalMinutes: widget.totalMinutes,
                  );
                  final int minuteUnwrapped = _unwrapMinute(
                    minuteRaw,
                    previousMinute: _lastDragMinute,
                    maxMinutes: widget.totalMinutes,
                  );
                  _lastDragMinute = minuteUnwrapped;
                  final int minute = _snapMinute(
                    minuteUnwrapped,
                    snapMinutes: widget.snapMinutes,
                    maxMinutes: widget.totalMinutes,
                  );

                  int start = widget.start;
                  int end = widget.end;
                  if (_dragging == _HandleDrag.start) {
                    start = minute.clamp(
                      widget.minStart,
                      end - widget.minDurationMinutes,
                    );
                  } else if (_dragging == _HandleDrag.end) {
                    end = minute.clamp(
                      start + widget.minDurationMinutes,
                      widget.maxEnd,
                    );
                  }
                  final int tickMinute = _dragging == _HandleDrag.start
                      ? start
                      : end;
                  if (_lastFeedbackMinute != tickMinute) {
                    _lastFeedbackMinute = tickMinute;
                    HapticFeedback.lightImpact();
                    SystemSound.play(SystemSoundType.click);
                  }
                  _lastStart = start;
                  _lastEnd = end;
                  widget.onChanged(start: start, end: end);
                },
                onPanEnd: (_) {
                  final _HandleDrag? drag = _dragging;
                  _dragging = null;
                  _lastDragMinute = null;
                  _lastFeedbackMinute = null;
                  if (drag == null) return;
                  final int start = _lastStart ?? widget.start;
                  final int end = _lastEnd ?? widget.end;
                  widget.onChangeEnd?.call(start: start, end: end);
                },
                onPanCancel: () {
                  _dragging = null;
                  _lastDragMinute = null;
                  _lastFeedbackMinute = null;
                },
                child: const SizedBox.expand(),
              ),
            ),
          ],
        );
      },
    );
  }

  void _nudgeStart(int deltaMinutes) {
    final int target = _snapMinute(
      widget.start + deltaMinutes,
      snapMinutes: widget.snapMinutes,
      maxMinutes: widget.totalMinutes,
    );
    final int start = target.clamp(
      widget.minStart,
      widget.end - widget.minDurationMinutes,
    );
    _lastStart = start;
    _lastEnd = widget.end;
    widget.onChanged(start: start, end: widget.end);
    widget.onChangeEnd?.call(start: start, end: widget.end);
  }

  void _nudgeEnd(int deltaMinutes) {
    final int target = _snapMinute(
      widget.end + deltaMinutes,
      snapMinutes: widget.snapMinutes,
      maxMinutes: widget.totalMinutes,
    );
    final int end = target.clamp(
      widget.start + widget.minDurationMinutes,
      widget.maxEnd,
    );
    _lastStart = widget.start;
    _lastEnd = end;
    widget.onChanged(start: widget.start, end: end);
    widget.onChangeEnd?.call(start: widget.start, end: end);
  }

  static int _snapMinute(
    int minute, {
    required int snapMinutes,
    required int maxMinutes,
  }) {
    if (snapMinutes <= 1) return minute.clamp(0, maxMinutes);
    final int q = (minute / snapMinutes).round();
    return (q * snapMinutes).clamp(0, maxMinutes);
  }

  static int _minuteFromPoint({
    required Offset point,
    required Offset center,
    required double startAngle,
    required int dayStartHour,
    required int totalMinutes,
  }) {
    double angle = atan2(point.dy - center.dy, point.dx - center.dx);
    if (angle < 0) angle += 2 * pi;
    final int minuteOfDay = rtpMinuteOfDayForAngle(
      angle: angle,
      startAngle: startAngle,
    );
    return (minuteOfDay - (dayStartHour * 60)).clamp(0, totalMinutes);
  }

  static int _unwrapMinute(
    int minute, {
    required int? previousMinute,
    required int maxMinutes,
  }) {
    if (previousMinute == null) return minute.clamp(0, maxMinutes);
    final int half = (maxMinutes / 2).floor();
    int candidate = minute;
    int diff = candidate - previousMinute;
    if (diff.abs() <= half) return candidate.clamp(0, maxMinutes);

    if (diff > 0) {
      candidate -= maxMinutes;
    } else {
      candidate += maxMinutes;
    }
    return candidate.clamp(0, maxMinutes);
  }
}

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: kRtpHandleFill,
        shape: BoxShape.circle,
        border: Border.all(color: kRtpHandleBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            color: kRtpSelectedArc,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

enum _HandleDrag { start, end }

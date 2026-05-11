import 'dart:math';

import 'package:flutter/material.dart';

import '../radial_time_picker_config.dart';
import '../theme/radial_time_picker_theme.dart';

class RingTapLayer extends StatefulWidget {
  const RingTapLayer({
    super.key,
    required this.onTapMinute,
    this.onDragCreateStart,
    this.onDragCreateUpdate,
    this.onDragCreateEnd,
    required this.startAngle,
    required this.sweepAngle,
    required this.dayStartHour,
    required this.totalMinutes,
  });

  final ValueChanged<int> onTapMinute;
  final ValueChanged<int>? onDragCreateStart;
  final ValueChanged<int>? onDragCreateUpdate;
  final VoidCallback? onDragCreateEnd;
  final double startAngle;
  final double sweepAngle;
  final int dayStartHour;
  final int totalMinutes;

  @override
  State<RingTapLayer> createState() => _RingTapLayerState();
}

class _RingTapLayerState extends State<RingTapLayer> {
  int? _downMinute;
  bool _dragCreateStartedOnDown = false;
  bool _panHappened = false;

  int? _minuteAtOffset({required Offset localPosition, required Size size}) {
    final Offset c = size.center(Offset.zero);
    final double dx = localPosition.dx - c.dx;
    final double dy = localPosition.dy - c.dy;
    final double dist = sqrt(dx * dx + dy * dy);

    final double outerR = (size.shortestSide / 2) - kRtpOuterPadding;
    final double innerR = outerR - kRtpSelectedStroke - 18;
    if (dist < innerR || dist > outerR) return null;

    double angle = atan2(dy, dx);
    if (angle < 0) angle += 2 * pi;
    final int minuteOfDay = rtpMinuteOfDayForAngle(
      angle: angle,
      startAngle: widget.startAngle,
    );
    return (minuteOfDay - (widget.dayStartHour * 60)).clamp(
      0,
      widget.totalMinutes - 1,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            final Size size = constraints.biggest;
            _downMinute = _minuteAtOffset(
              localPosition: d.localPosition,
              size: size,
            );
            _panHappened = false;

            if (widget.onDragCreateStart == null) return;
            final int? minute = _downMinute;
            if (minute == null) return;
            _dragCreateStartedOnDown = true;
            widget.onDragCreateStart?.call(minute);
          },
          onTapUp: (d) {
            final Size size = constraints.biggest;
            final int? minute =
                _downMinute ??
                _minuteAtOffset(localPosition: d.localPosition, size: size);
            _downMinute = null;
            if (minute == null) return;
            if (_dragCreateStartedOnDown) {
              if (_panHappened) {
                widget.onDragCreateEnd?.call();
              } else {
                widget.onTapMinute(minute);
              }
              _dragCreateStartedOnDown = false;
              _panHappened = false;
              return;
            }

            widget.onTapMinute(minute);
          },
          onTapCancel: () {
            _downMinute = null;
            if (_dragCreateStartedOnDown) {
              widget.onDragCreateEnd?.call();
            }
            _dragCreateStartedOnDown = false;
            _panHappened = false;
          },
          onPanStart: widget.onDragCreateStart == null
              ? null
              : (d) {
                  if (_dragCreateStartedOnDown) return;
                  final Size size = constraints.biggest;
                  final int? minute =
                      _downMinute ??
                      _minuteAtOffset(
                        localPosition: d.localPosition,
                        size: size,
                      );
                  if (minute == null) return;
                  _dragCreateStartedOnDown = true;
                  widget.onDragCreateStart?.call(minute);
                },
          onPanUpdate: widget.onDragCreateUpdate == null
              ? null
              : (d) {
                  final Size size = constraints.biggest;
                  final int? minute = _minuteAtOffset(
                    localPosition: d.localPosition,
                    size: size,
                  );
                  if (minute == null) return;
                  _panHappened = true;
                  widget.onDragCreateUpdate?.call(minute);
                },
          onPanEnd: widget.onDragCreateEnd == null
              ? null
              : (_) {
                  _downMinute = null;
                  _dragCreateStartedOnDown = false;
                  _panHappened = false;
                  widget.onDragCreateEnd?.call();
                },
          onPanCancel: widget.onDragCreateEnd == null
              ? null
              : () {
                  _downMinute = null;
                  _dragCreateStartedOnDown = false;
                  _panHappened = false;
                  widget.onDragCreateEnd?.call();
                },
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

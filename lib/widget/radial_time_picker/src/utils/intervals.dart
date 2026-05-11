import 'package:flutter/material.dart';

class MinuteInterval {
  const MinuteInterval({required this.start, required this.end});

  final int start;
  final int end;
}

MinuteInterval? findContainingInterval(
  List<MinuteInterval> intervals,
  int minute,
) {
  for (final i in intervals) {
    if (minute >= i.start && minute < i.end) return i;
  }
  return null;
}

class ColoredMinuteInterval {
  const ColoredMinuteInterval({
    required this.start,
    required this.end,
    required this.color,
  });

  final int start;
  final int end;
  final Color color;
}

List<MinuteInterval> mergeIntervals(List<MinuteInterval> raw) {
  raw.sort((a, b) => a.start.compareTo(b.start));
  final List<MinuteInterval> merged = [];
  for (final i in raw) {
    if (merged.isEmpty) {
      merged.add(i);
      continue;
    }
    final MinuteInterval last = merged.last;
    if (i.start < last.end) {
      merged[merged.length - 1] = MinuteInterval(
        start: last.start,
        end: i.end > last.end ? i.end : last.end,
      );
    } else {
      merged.add(i);
    }
  }
  return merged;
}

List<MinuteInterval> overlapIntervals(List<MinuteInterval> raw) {
  final List<_Endpoint> points = [];
  for (final i in raw) {
    points.add(_Endpoint(minute: i.start, delta: 1));
    points.add(_Endpoint(minute: i.end, delta: -1));
  }
  points.sort((a, b) {
    final int c = a.minute.compareTo(b.minute);
    if (c != 0) return c;
    return a.delta.compareTo(b.delta);
  });

  int count = 0;
  int? overlapStart;
  final List<MinuteInterval> overlaps = [];

  for (int idx = 0; idx < points.length; idx++) {
    final _Endpoint p = points[idx];

    final int prevCount = count;
    count += p.delta;

    final bool entered = prevCount < 2 && count >= 2;
    final bool exited = prevCount >= 2 && count < 2;

    if (entered) {
      overlapStart = p.minute;
    } else if (exited && overlapStart != null) {
      final int end = p.minute;
      if (end > overlapStart) {
        overlaps.add(MinuteInterval(start: overlapStart, end: end));
      }
      overlapStart = null;
    }
  }

  return mergeIntervals(overlaps);
}

class _Endpoint {
  const _Endpoint({required this.minute, required this.delta});
  final int minute;
  final int delta;
}

List<MinuteInterval> freeGaps({
  required List<MinuteInterval> occupied,
  required int totalMinutes,
  required int minSelectableMinutes,
}) {
  final List<MinuteInterval> gaps = [];
  int cursor = 0;
  for (final i in occupied) {
    if (i.start > cursor) {
      gaps.add(MinuteInterval(start: cursor, end: i.start));
    }
    cursor = i.end > cursor ? i.end : cursor;
  }
  if (cursor < totalMinutes) {
    gaps.add(MinuteInterval(start: cursor, end: totalMinutes));
  }
  return gaps.where((g) => (g.end - g.start) >= minSelectableMinutes).toList();
}

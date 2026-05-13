import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models/occupied_section.dart';
import 'models/selected_range.dart';
import 'radial_time_picker_config.dart';
import 'theme/radial_time_picker_theme.dart';
import 'utils/date_label.dart';
import 'utils/intervals.dart';
import 'utils/time_format.dart';
import 'widgets/circle_control.dart';
import 'widgets/time_arc_ring.dart';

typedef BusySegmentTapCallback =
    void Function(SelectedRange range, List<OccupiedSection> sections);

class RadialTimePicker extends StatefulWidget {
  const RadialTimePicker({
    super.key,
    required this.occupiedSections,
    this.onChanged,
    this.onChangeEnd,
    this.onOccupiedSectionTap,
    this.onBusySegmentTap,
    this.initialDate,
    this.minDate,
    this.maxDate,
    this.isDateEnabled,
    this.dayStartHour = kRtpDefaultDayStartHour,
    this.dayEndHour = kRtpDefaultDayEndHour,
  }) : assert(dayStartHour >= 0),
       assert(dayEndHour >= 0),
       assert(dayEndHour <= 24),
       assert(dayStartHour < dayEndHour);

  final List<OccupiedSection> occupiedSections;
  final ValueChanged<SelectedRange?>? onChanged;
  final ValueChanged<SelectedRange?>? onChangeEnd;
  final ValueChanged<OccupiedSection>? onOccupiedSectionTap;
  final BusySegmentTapCallback? onBusySegmentTap;
  final DateTime? initialDate;
  final DateTime? minDate;
  final DateTime? maxDate;
  final bool Function(DateTime date)? isDateEnabled;
  final int dayStartHour;
  final int dayEndHour;

  @override
  State<RadialTimePicker> createState() => _RadialTimePickerState();
}

class _RadialTimePickerState extends State<RadialTimePicker>
    with SingleTickerProviderStateMixin {
  static const String _emptyTimeText = 'Tocca una fascia libera';
  static const String _noAvailabilityText = 'Nessuna disponibilità';
  static const int _defaultSelectionMinutes = 60;
  static const int _snapMinutes = 15;
  static const Duration _rotationDuration = Duration(milliseconds: 1520);

  double _rotationAngle = 0;
  late final AnimationController _rotationController;
  Animation<double>? _rotationAnimation;

  int get _dayStartMinutes => widget.dayStartHour * 60;
  int get _dayEndMinutes => widget.dayEndHour * 60;
  int get _totalMinutes => _dayEndMinutes - _dayStartMinutes;

  late DateTime _selectedDate;
  int? _selectionStart;
  int? _selectionEnd;
  int? _selectionMinStart;
  int? _selectionMaxEnd;
  MinuteInterval? _dragCreateGap;
  int? _dragCreateAnchor;
  int? _dragCreateLastTickMinute;

  @override
  void initState() {
    super.initState();
    final DateTime now = DateTime.now();
    final DateTime initial = widget.initialDate ?? now;
    _selectedDate = DateTime(initial.year, initial.month, initial.day);
    if (!_isDateSelectable(_selectedDate)) {
      final DateTime? forward = _findNextSelectableDate(_selectedDate, 1);
      final DateTime? backward = _findNextSelectableDate(_selectedDate, -1);
      _selectedDate = forward ?? backward ?? _selectedDate;
    }

    _rotationController = AnimationController(
      vsync: this,
      duration: _rotationDuration,
    );
    _rotationController.addListener(() {
      final Animation<double>? anim = _rotationAnimation;
      if (anim == null) return;
      setState(() {
        _rotationAngle = anim.value;
      });
    });
    _rotationController.addStatusListener((status) {
      if (status != AnimationStatus.completed) return;
      setState(() {
        _rotationAngle = rtpNormalizeAngle(_rotationAngle);
      });
    });
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant RadialTimePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    _clampSelectionToCurrentDay();
  }

  void _emitSelection(ValueChanged<SelectedRange?>? cb) {
    if (_selectionStart == null || _selectionEnd == null) {
      cb?.call(null);
      return;
    }

    final DateTime start = _selectedDate.add(
      Duration(minutes: _dayStartMinutes + _selectionStart!),
    );
    final DateTime end = _selectedDate.add(
      Duration(minutes: _dayStartMinutes + _selectionEnd!),
    );
    cb?.call(SelectedRange(start: start, end: end));
  }

  DateTime _dayStart(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  List<ColoredMinuteInterval> _occupiedSegmentsForSelectedDay() {
    final DateTime dayStart = _dayStart(_selectedDate);
    final DateTime dayEnd = dayStart.add(const Duration(days: 1));

    final List<ColoredMinuteInterval> segments = [];
    for (int i = 0; i < widget.occupiedSections.length; i++) {
      final OccupiedSection s = widget.occupiedSections[i];
      if (s.end.isBefore(dayStart) || !s.start.isBefore(dayEnd)) continue;

      final DateTime clampedStart = s.start.isBefore(dayStart)
          ? dayStart
          : s.start;
      final DateTime clampedEnd = s.end.isAfter(dayEnd) ? dayEnd : s.end;

      final int startAbs = clampedStart.hour * 60 + clampedStart.minute;
      final int endAbs = clampedEnd.hour * 60 + clampedEnd.minute;

      final int start = (startAbs - _dayStartMinutes).clamp(0, _totalMinutes);
      final int end = (endAbs - _dayStartMinutes).clamp(0, _totalMinutes);
      if (end <= start) continue;

      segments.add(
        ColoredMinuteInterval(
          start: start,
          end: end,
          color: s.color ?? kRtpOccupiedPalette[i % kRtpOccupiedPalette.length],
        ),
      );
    }

    segments.sort((a, b) => a.start.compareTo(b.start));
    return segments;
  }

  List<MinuteInterval> _mergedOccupiedIntervalsForSelectedDay() {
    final List<ColoredMinuteInterval> segments =
        _occupiedSegmentsForSelectedDay();
    return mergeIntervals([
      for (final s in segments) MinuteInterval(start: s.start, end: s.end),
    ]);
  }

  void _clampSelectionToCurrentDay() {
    if (_selectionStart == null || _selectionEnd == null) return;

    final List<MinuteInterval> occupied =
        _mergedOccupiedIntervalsForSelectedDay();
    final List<MinuteInterval> free = freeGaps(
      occupied: occupied,
      totalMinutes: _totalMinutes,
      minSelectableMinutes: kRtpMinSelectableMinutes,
    );

    final int s = _selectionStart!;
    final int e = _selectionEnd!;

    MinuteInterval? containing;
    for (final g in free) {
      if (s >= g.start && e <= g.end) {
        containing = g;
        break;
      }
    }

    if (containing == null) {
      setState(() {
        _selectionStart = null;
        _selectionEnd = null;
        _selectionMinStart = null;
        _selectionMaxEnd = null;
      });
      widget.onChanged?.call(null);
      return;
    }

    final MinuteInterval containingInterval = containing;
    setState(() {
      _selectionMinStart = containingInterval.start;
      _selectionMaxEnd = containingInterval.end;

      _selectionStart = _selectionStart!.clamp(
        _selectionMinStart!,
        _selectionMaxEnd!,
      );
      _selectionEnd = _selectionEnd!.clamp(
        _selectionMinStart!,
        _selectionMaxEnd!,
      );

      if ((_selectionEnd! - _selectionStart!) < kRtpMinSelectableMinutes) {
        _selectionEnd = (_selectionStart! + kRtpMinSelectableMinutes).clamp(
          _selectionMinStart!,
          _selectionMaxEnd!,
        );
      }
    });

    _emitSelection(widget.onChanged);
  }

  bool _isDateSelectable(DateTime date) {
    final DateTime d = _dayStart(date);
    if (widget.minDate != null && d.isBefore(_dayStart(widget.minDate!))) {
      return false;
    }
    if (widget.maxDate != null && d.isAfter(_dayStart(widget.maxDate!))) {
      return false;
    }
    return widget.isDateEnabled?.call(d) ?? true;
  }

  DateTime? _findNextSelectableDate(DateTime from, int stepDays) {
    DateTime cursor = _dayStart(from);
    for (int i = 0; i < 370; i++) {
      cursor = cursor.add(Duration(days: stepDays));
      if (_isDateSelectable(cursor)) return cursor;
    }
    return null;
  }

  Future<void> _pickDate() async {
    final DateTime firstDate = widget.minDate ?? DateTime(2000);
    final DateTime lastDate = widget.maxDate ?? DateTime(2100);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: firstDate,
      lastDate: lastDate,
      selectableDayPredicate: _isDateSelectable,
    );
    if (picked == null) return;
    _setSelectedDate(DateTime(picked.year, picked.month, picked.day));
  }

  int _snapMinute(int minute) {
    final int q = (minute / _snapMinutes).round();
    return (q * _snapMinutes).clamp(0, _totalMinutes);
  }

  void _setSelectedDate(DateTime date) {
    setState(() {
      _selectedDate = _dayStart(date);
      _selectionStart = null;
      _selectionEnd = null;
      _selectionMinStart = null;
      _selectionMaxEnd = null;
    });
    widget.onChanged?.call(null);
  }

  void _onTapMinute(int minute) {
    final List<MinuteInterval> raw = _rawOccupiedIntervalsForSelectedDay();
    final List<MinuteInterval> busy = mergeIntervals([for (final i in raw) i]);

    final MinuteInterval? busySegment = findContainingInterval(busy, minute);
    if (busySegment != null) {
      _onTapBusySegment(busySegment);
      return;
    }

    final List<MinuteInterval> free = freeGaps(
      occupied: busy,
      totalMinutes: _totalMinutes,
      minSelectableMinutes: kRtpMinSelectableMinutes,
    );
    if (free.isEmpty) return;

    final MinuteInterval? gap = findContainingInterval(free, minute);
    if (gap == null) return;

    final int gapLen = gap.end - gap.start;
    final int unclamped = gapLen < _defaultSelectionMinutes
        ? gapLen
        : _defaultSelectionMinutes;
    final int duration = ((unclamped / _snapMinutes).floor() * _snapMinutes)
        .clamp(kRtpMinSelectableMinutes, _defaultSelectionMinutes);

    final int tap = _snapMinute(minute);
    int start = _snapMinute(tap - duration ~/ 2);
    final int maxStart = gap.end - duration;
    start = start.clamp(gap.start, maxStart);
    if (start > maxStart) start = maxStart;

    final int end = (start + duration).clamp(
      gap.start + kRtpMinSelectableMinutes,
      gap.end,
    );

    setState(() {
      _selectionMinStart = gap.start;
      _selectionMaxEnd = gap.end;
      _selectionStart = start;
      _selectionEnd = end;
    });
    _emitSelection(widget.onChanged);
    _emitSelection(widget.onChangeEnd);
  }

  void _onDragCreateStart(int minute) {
    final List<MinuteInterval> raw = _rawOccupiedIntervalsForSelectedDay();
    final List<MinuteInterval> busy = mergeIntervals([for (final i in raw) i]);
    final MinuteInterval? busySegment = findContainingInterval(busy, minute);
    if (busySegment != null) return;

    final List<MinuteInterval> free = freeGaps(
      occupied: busy,
      totalMinutes: _totalMinutes,
      minSelectableMinutes: kRtpMinSelectableMinutes,
    );
    final MinuteInterval? gap = findContainingInterval(free, minute);
    if (gap == null) return;

    int anchor = _snapMinute(minute);
    anchor = anchor.clamp(gap.start, gap.end);
    if (anchor > gap.end - kRtpMinSelectableMinutes) {
      anchor = gap.end - kRtpMinSelectableMinutes;
    }
    anchor = anchor.clamp(gap.start, gap.end - kRtpMinSelectableMinutes);

    final int start = anchor;
    final int end = (anchor + kRtpMinSelectableMinutes).clamp(
      gap.start + kRtpMinSelectableMinutes,
      gap.end,
    );

    setState(() {
      _dragCreateGap = gap;
      _dragCreateAnchor = anchor;
      _dragCreateLastTickMinute = anchor;
      _selectionMinStart = gap.start;
      _selectionMaxEnd = gap.end;
      _selectionStart = start;
      _selectionEnd = end;
    });
    _emitSelection(widget.onChanged);
  }

  void _onDragCreateUpdate(int minute) {
    final MinuteInterval? gap = _dragCreateGap;
    final int? anchor = _dragCreateAnchor;
    if (gap == null || anchor == null) return;

    final int cur = _snapMinute(minute).clamp(gap.start, gap.end);

    int start;
    int end;
    if (cur >= anchor) {
      start = anchor;
      end = cur;
      if (end - start < kRtpMinSelectableMinutes) {
        end = start + kRtpMinSelectableMinutes;
      }
      end = end.clamp(gap.start + kRtpMinSelectableMinutes, gap.end);
    } else {
      end = anchor;
      start = cur;
      if (end - start < kRtpMinSelectableMinutes) {
        start = end - kRtpMinSelectableMinutes;
      }
      start = start.clamp(gap.start, gap.end - kRtpMinSelectableMinutes);
    }

    if (start == _selectionStart && end == _selectionEnd) return;

    setState(() {
      _selectionStart = start;
      _selectionEnd = end;
    });
    final int tickMinute = cur;
    if (_dragCreateLastTickMinute != tickMinute) {
      _dragCreateLastTickMinute = tickMinute;
      HapticFeedback.lightImpact();
      SystemSound.play(SystemSoundType.click);
    }
    _emitSelection(widget.onChanged);
  }

  void _onDragCreateEnd() {
    if (_dragCreateGap == null) return;
    setState(() {
      _dragCreateGap = null;
      _dragCreateAnchor = null;
      _dragCreateLastTickMinute = null;
    });
    _emitSelection(widget.onChangeEnd);
  }

  void _onTapBusySegment(MinuteInterval segment) {
    final List<OccupiedSection> items = _occupiedSectionsForBusySegment(
      segment,
    );

    final DateTime start = _selectedDate.add(
      Duration(minutes: _dayStartMinutes + segment.start),
    );
    final DateTime end = _selectedDate.add(
      Duration(minutes: _dayStartMinutes + segment.end),
    );
    final SelectedRange range = SelectedRange(start: start, end: end);

    if (widget.onBusySegmentTap != null) {
      widget.onBusySegmentTap?.call(range, items);
      return;
    }
    _showBusyBottomSheet(items);
  }

  List<MinuteInterval> _rawOccupiedIntervalsForSelectedDay() {
    final DateTime dayStart = _dayStart(_selectedDate);
    final DateTime dayEnd = dayStart.add(const Duration(days: 1));

    final List<MinuteInterval> out = [];
    for (final s in widget.occupiedSections) {
      if (s.end.isBefore(dayStart) || !s.start.isBefore(dayEnd)) continue;

      final DateTime clampedStart = s.start.isBefore(dayStart)
          ? dayStart
          : s.start;
      final DateTime clampedEnd = s.end.isAfter(dayEnd) ? dayEnd : s.end;

      final int startAbs = clampedStart.hour * 60 + clampedStart.minute;
      final int endAbs = clampedEnd.hour * 60 + clampedEnd.minute;

      final int start = (startAbs - _dayStartMinutes).clamp(0, _totalMinutes);
      final int end = (endAbs - _dayStartMinutes).clamp(0, _totalMinutes);
      if (end > start) out.add(MinuteInterval(start: start, end: end));
    }

    return out;
  }

  List<OccupiedSection> _occupiedSectionsForBusySegment(
    MinuteInterval segment,
  ) {
    final DateTime dayStart = _dayStart(_selectedDate);
    final DateTime dayEnd = dayStart.add(const Duration(days: 1));

    final List<OccupiedSection> items = [];
    for (final s in widget.occupiedSections) {
      if (s.end.isBefore(dayStart) || !s.start.isBefore(dayEnd)) continue;

      final DateTime clampedStart = s.start.isBefore(dayStart)
          ? dayStart
          : s.start;
      final DateTime clampedEnd = s.end.isAfter(dayEnd) ? dayEnd : s.end;

      final int startAbs = clampedStart.hour * 60 + clampedStart.minute;
      final int endAbs = clampedEnd.hour * 60 + clampedEnd.minute;

      final int start = (startAbs - _dayStartMinutes).clamp(0, _totalMinutes);
      final int end = (endAbs - _dayStartMinutes).clamp(0, _totalMinutes);
      if (end <= segment.start || start >= segment.end) continue;
      items.add(s);
    }

    items.sort((a, b) => a.start.compareTo(b.start));
    return items;
  }

  Future<void> _showBusyBottomSheet(List<OccupiedSection> items) async {
    if (items.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemBuilder: (context, index) {
              final OccupiedSection s = items[index];
              final int sa = s.start.hour * 60 + s.start.minute;
              final int ea = s.end.hour * 60 + s.end.minute;
              final String time = '${formatHm(sa)} – ${formatHm(ea)}';

              return ListTile(
                leading: Icon(s.icon),
                title: Text(s.description),
                subtitle: Text(time),
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onOccupiedSectionTap?.call(s);
                },
              );
            },
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemCount: items.length,
          ),
        );
      },
    );
  }

  void _onSelectionChanged({required int start, required int end}) {
    setState(() {
      _selectionStart = start;
      _selectionEnd = end;
    });
    _emitSelection(widget.onChanged);
  }

  void _onSelectionChangeEnd({required int start, required int end}) {
    setState(() {
      _selectionStart = start;
      _selectionEnd = end;
    });
    _emitSelection(widget.onChangeEnd);
  }

  static double _shortestAngleDelta(double from, double to) {
    final double a = rtpNormalizeAngle(from);
    final double b = rtpNormalizeAngle(to);
    double d = b - a;
    if (d > pi) d -= 2 * pi;
    if (d < -pi) d += 2 * pi;
    return d;
  }

  void _rotateToHour(int hour) {
    final double start = kRtpStartAngle + _rotationAngle;
    final double current = rtpAngleForMinuteOfDay(
      minuteOfDay: (hour * 60).clamp(0, 1440),
      startAngle: start,
    );
    const double topAngle = 3 * pi / 2;
    final double delta = _shortestAngleDelta(current, topAngle);
    final double from = _rotationAngle;
    final double to = _rotationAngle + delta;

    _rotationAnimation = Tween<double>(begin: from, end: to).animate(
      CurvedAnimation(parent: _rotationController, curve: Curves.easeOutCubic),
    );
    _rotationController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final List<MinuteInterval> raw = _rawOccupiedIntervalsForSelectedDay();
    final List<ColoredMinuteInterval> occupiedSegments =
        _occupiedSegmentsForSelectedDay();
    final List<MinuteInterval> busySegments = mergeIntervals([
      for (final i in raw) i,
    ]);
    final List<MinuteInterval> overlapSegments = overlapIntervals([
      for (final i in raw) i,
    ]);
    final List<MinuteInterval> free = freeGaps(
      occupied: busySegments,
      totalMinutes: _totalMinutes,
      minSelectableMinutes: kRtpMinSelectableMinutes,
    );

    final bool selectionEnabled = free.isNotEmpty;

    final DateTime dayStart = _dayStart(_selectedDate);
    final DateTime windowStart = dayStart.add(
      Duration(minutes: _dayStartMinutes),
    );
    final DateTime windowEnd = dayStart.add(Duration(minutes: _dayEndMinutes));
    bool busyContinuesBeforeWindow = false;
    bool busyContinuesAfterWindow = false;
    for (final s in widget.occupiedSections) {
      if (s.end.isBefore(dayStart) ||
          !s.start.isBefore(dayStart.add(const Duration(days: 1)))) {
        continue;
      }
      if (s.start.isBefore(windowStart) && s.end.isAfter(windowStart)) {
        busyContinuesBeforeWindow = true;
      }
      if (s.start.isBefore(windowEnd) && s.end.isAfter(windowEnd)) {
        busyContinuesAfterWindow = true;
      }
      if (busyContinuesBeforeWindow && busyContinuesAfterWindow) break;
    }

    final DateTime? prevDate = _findNextSelectableDate(_selectedDate, -1);
    final DateTime? nextDate = _findNextSelectableDate(_selectedDate, 1);

    final String dateLabel = italianDayLabel(_selectedDate);

    final int? s = _selectionStart;
    final int? e = _selectionEnd;

    final String timeLabel = (s == null || e == null)
        ? (selectionEnabled ? _emptyTimeText : _noAvailabilityText)
        : '${formatHm(_dayStartMinutes + s)} – ${formatHm(_dayStartMinutes + e)}';

    final String durationLabel = (s == null || e == null)
        ? ''
        : formatDurationMinutes(e - s);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              CircleControl(
                icon: Icons.chevron_left,
                onPressed: prevDate == null
                    ? null
                    : () => _setSelectedDate(prevDate),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Center(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: _pickDate,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              dateLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              softWrap: false,
                              style: const TextStyle(
                                color: kRtpTextPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.keyboard_arrow_down,
                            color: kRtpTextSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              CircleControl(
                icon: Icons.chevron_right,
                onPressed: nextDate == null
                    ? null
                    : () => _setSelectedDate(nextDate),
              ),
              const SizedBox(width: 12),
              CircleControl(icon: Icons.calendar_month, onPressed: _pickDate),
            ],
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double maxDiameterByHeight =
                    ((constraints.maxHeight - kRtpRingStroke) * 2).clamp(
                      0.0,
                      kRtpMaxRingSize,
                    );
                final double ringDiameter = min(
                  constraints.maxWidth,
                  maxDiameterByHeight,
                );

                final double ringViewportHeight =
                    (ringDiameter / 2) + kRtpRingStroke;
                final double height = min(
                  constraints.maxHeight,
                  ringViewportHeight,
                );

                return SizedBox(
                  width: ringDiameter,
                  height: height,
                  child: TimeArcRing(
                    date: _selectedDate,
                    occupiedSections: widget.occupiedSections,
                    occupiedSegments: occupiedSegments,
                    busySegments: busySegments,
                    overlapSegments: overlapSegments,
                    busyContinuesBeforeWindow: busyContinuesBeforeWindow,
                    busyContinuesAfterWindow: busyContinuesAfterWindow,
                    dayStartHour: widget.dayStartHour,
                    dayEndHour: widget.dayEndHour,
                    startAngle: kRtpStartAngle + _rotationAngle,
                    sweepAngle: kRtpSweepAngle,
                    totalMinutes: _totalMinutes,
                    selectionStart: _selectionStart,
                    selectionEnd: _selectionEnd,
                    selectionMinStart: _selectionMinStart,
                    selectionMaxEnd: _selectionMaxEnd,
                    onTapMinute: selectionEnabled ? _onTapMinute : (_) {},
                    onDragCreateStart: selectionEnabled
                        ? _onDragCreateStart
                        : null,
                    onDragCreateUpdate: selectionEnabled
                        ? _onDragCreateUpdate
                        : null,
                    onDragCreateEnd: selectionEnabled ? _onDragCreateEnd : null,
                    onHourLabelTap: _rotateToHour,
                    onSelectionChanged: _onSelectionChanged,
                    onSelectionChangeEnd: _onSelectionChangeEnd,
                    centerTitle: 'Nuovo\nappuntamento',
                    centerTime: timeLabel,
                    centerDuration: durationLabel,
                    emptyTimeText: _emptyTimeText,
                    selectionEnabled: selectionEnabled,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

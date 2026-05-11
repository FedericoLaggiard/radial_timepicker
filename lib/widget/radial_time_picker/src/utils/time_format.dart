String formatHm(int absoluteMinutes) {
  final int h = absoluteMinutes ~/ 60;
  final int m = absoluteMinutes % 60;
  final String hh = h.toString().padLeft(2, '0');
  final String mm = m.toString().padLeft(2, '0');
  return '$hh:$mm';
}

String formatDurationMinutes(int minutes) {
  final int h = minutes ~/ 60;
  final int m = minutes % 60;
  if (h > 0 && m > 0) return '${h}h ${m}m';
  if (h > 0) return '${h}h';
  return '${m}m';
}

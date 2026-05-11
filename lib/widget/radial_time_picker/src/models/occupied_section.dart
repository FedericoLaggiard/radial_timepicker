import 'package:flutter/material.dart';

class OccupiedSection {
  const OccupiedSection({
    required this.id,
    required this.start,
    required this.end,
    required this.icon,
    required this.description,
    this.color,
    this.isTentative = false,
    this.isPrivate = false,
  });

  final String id;
  final DateTime start;
  final DateTime end;
  final IconData icon;
  final String description;
  final Color? color;
  final bool isTentative;
  final bool isPrivate;
}

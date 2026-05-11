import 'package:calendar_picker/widget/radial_time_picker/radial_time_picker.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calendar Picker',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F9FF),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    final DateTime day = DateTime(now.year, now.month, now.day);

    return Scaffold(
      body: SafeArea(
        child: RadialTimePicker(
          occupiedSections: [
            OccupiedSection(
              id: 'slot-8-9',
              start: day.add(const Duration(hours: 8)),
              end: day.add(const Duration(hours: 9)),
              icon: Icons.groups,
              description: 'Riunione',
            ),
            OccupiedSection(
              id: 'slot-15-16',
              start: day.add(const Duration(hours: 15)),
              end: day.add(const Duration(hours: 16)),
              icon: Icons.book,
              description: 'Studio',
            ),
          ],
          onChanged: (_) {},
        ),
      ),
    );
  }
}

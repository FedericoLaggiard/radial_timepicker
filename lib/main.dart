import 'package:calendar_picker/widget/radial_time_picker/radial_time_picker.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const App());
}

Color _eventColor(String seed) {
  final int raw = seed.hashCode;
  final double hue = (raw % 360).toDouble();
  return HSLColor.fromAHSL(0.32, hue, 0.65, 0.55).toColor();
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
              id: 'evt-standup-0930',
              start: day.add(const Duration(minutes: 9 * 60 + 30)),
              end: day.add(const Duration(minutes: 10 * 60)),
              icon: Icons.groups,
              description: 'StandUp [Interno]...',
              color: _eventColor('evt-standup-0930'),
            ),
            OccupiedSection(
              id: 'evt-daily-assistente-1000',
              start: day.add(const Duration(minutes: 10 * 60)),
              end: day.add(const Duration(minutes: 10 * 60 + 30)),
              icon: Icons.support_agent,
              description: 'Daily - Assistente...',
              color: _eventColor('evt-daily-assistente-1000'),
            ),
            OccupiedSection(
              id: 'evt-ai-rdv-1100',
              start: day.add(const Duration(minutes: 11 * 60)),
              end: day.add(const Duration(minutes: 12 * 60)),
              icon: Icons.lightbulb,
              description: 'AI RdV: brainstorming fase 2',
              color: _eventColor('evt-ai-rdv-1100'),
            ),
            OccupiedSection(
              id: 'evt-new-deal-1200',
              start: day.add(const Duration(minutes: 12 * 60)),
              end: day.add(const Duration(minutes: 13 * 60)),
              icon: Icons.mail,
              description: 'RE: New Deal sheet update',
              color: _eventColor('evt-new-deal-1200'),
            ),
            OccupiedSection(
              id: 'evt-http-errore-1430',
              start: day.add(const Duration(minutes: 14 * 60 + 30)),
              end: day.add(const Duration(minutes: 15 * 60)),
              icon: Icons.bug_report,
              description: 'Verifica Errore HTTP...',
              color: _eventColor('evt-http-errore-1430'),
            ),
          ],
          onChanged: (_) {},
        ),
      ),
    );
  }
}

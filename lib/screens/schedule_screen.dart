import 'package:flutter/material.dart';

import '../models/course.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/course_editor.dart';
import 'pool_screen.dart';

class _Slot {
  final Course course;
  final Session session;

  _Slot(this.course, this.session);
}

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ders Programı')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: appState,
          builder: (context, _) => _body(context),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final courses = appState.selectedCourses;
    if (courses.isEmpty) {
      return EmptyState(
        icon: Icons.calendar_month_rounded,
        title: 'Programın boş',
        message: 'Ders Havuzu\'ndan bu dönem alacağın dersleri seç.',
        buttonText: 'Ders Havuzu',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PoolScreen()),
        ),
      );
    }

    final conflicts = appState.conflictCodes;
    final byDay = <int, List<_Slot>>{};
    final unscheduled = <Course>[];
    for (final c in courses) {
      final sessions = appState.infoOf(c.code).sessions;
      if (sessions.isEmpty) unscheduled.add(c);
      for (final s in sessions) {
        byDay.putIfAbsent(s.day, () => []).add(_Slot(c, s));
      }
    }

    final today = DateTime.now().weekday;
    final children = <Widget>[];

    if (conflicts.isNotEmpty) {
      children.add(
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.orange.withAlpha(40),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.deepOrange),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Bazı derslerin saatleri çakışıyor (turuncu çerçeveli kartlar).',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );
      children.add(const SizedBox(height: 12));
    }

    for (var day = 1; day <= 7; day++) {
      final slots = byDay[day];
      if (slots == null || slots.isEmpty) continue;
      slots.sort((a, b) => a.session.start.compareTo(b.session.start));
      children.add(_dayHeader(context, day, day == today));
      for (final s in slots) {
        children.add(_slotCard(context, s, conflicts.contains(s.course.code)));
        children.add(const SizedBox(height: 10));
      }
      children.add(const SizedBox(height: 8));
    }

    if (unscheduled.isNotEmpty) {
      children.add(
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            'Saati girilmemiş dersler',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
      );
      for (final c in unscheduled) {
        children.add(
          SoftCard(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${c.name}\n${c.code}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: () => showCourseEditor(context, c),
                  child: const Text('Saat ekle'),
                ),
              ],
            ),
          ),
        );
        children.add(const SizedBox(height: 10));
      }
    }

    return ListView(padding: const EdgeInsets.all(16), children: children);
  }

  Widget _dayHeader(BuildContext context, int day, bool isToday) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Flexible(
            child: Text(
              dayNames[day],
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: isToday ? scheme.primary : Colors.black87,
              ),
            ),
          ),
          if (isToday) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Bugün',
                style: TextStyle(color: Colors.white, fontSize: 11),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _slotCard(BuildContext context, _Slot slot, bool conflict) {
    final scheme = Theme.of(context).colorScheme;
    final info = appState.infoOf(slot.course.code);
    final details = <String>[
      if (info.room.isNotEmpty) 'Sınıf: ${info.room}',
      if (info.instructor.isNotEmpty) info.instructor,
    ].join(' • ');

    return SoftCard(
      borderColor: conflict ? Colors.deepOrange : null,
      onTap: () => showCourseEditor(context, slot.course),
      child: Row(
        children: [
          Container(
            width: 76,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  slot.session.timeText.split(' - ').first,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                Text(
                  slot.session.timeText.split(' - ').last,
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onPrimaryContainer.withAlpha(200),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slot.course.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  slot.course.code,
                  style: const TextStyle(color: Colors.black54, fontSize: 13),
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    details,
                    style: const TextStyle(color: Colors.black54, fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
          if (conflict)
            const Icon(Icons.warning_amber_rounded, color: Colors.deepOrange),
        ],
      ),
    );
  }
}

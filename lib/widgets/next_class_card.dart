import 'dart:async';

import 'package:flutter/material.dart';

import '../models/course.dart';
import '../state/app_state.dart';
import '../utils.dart';

class _Next {
  final Course course;
  final Session session;
  final DateTime start;
  final DateTime end;

  _Next(this.course, this.session, this.start, this.end);
}

_Next? _findNext(DateTime now) {
  _Next? best;
  for (final c in appState.selectedCourses) {
    for (final s in appState.infoOf(c.code).sessions) {
      for (var add = 0; add < 8; add++) {
        final day = DateTime(now.year, now.month, now.day + add);
        if (day.weekday != s.day) continue;
        final start = DateTime(
          day.year,
          day.month,
          day.day,
          s.start ~/ 60,
          s.start % 60,
        );
        final end = DateTime(
          day.year,
          day.month,
          day.day,
          s.end ~/ 60,
          s.end % 60,
        );
        if (!end.isAfter(now)) continue;
        if (best == null || start.isBefore(best.start)) {
          best = _Next(c, s, start, end);
        }
        break;
      }
    }
  }
  return best;
}

String _duration(Duration d) {
  if (d.inMinutes < 1) return 'birkaç saniye';
  final days = d.inDays;
  final hours = d.inHours % 24;
  final minutes = d.inMinutes % 60;
  if (days > 0) return '$days gün $hours sa';
  if (d.inHours > 0) return '${d.inHours} sa $minutes dk';
  return '$minutes dk';
}

String _dayLabel(DateTime now, DateTime target) {
  final today = DateTime(now.year, now.month, now.day);
  final that = DateTime(target.year, target.month, target.day);
  final diff = that.difference(today).inDays;
  if (diff == 0) return 'Bugün';
  if (diff == 1) return 'Yarın';
  return dayNames[target.weekday];
}

/// Seçili derslere göre canlı güncellenen "Sıradaki Ders" kartı.
class NextClassCard extends StatefulWidget {
  const NextClassCard({super.key});

  @override
  State<NextClassCard> createState() => _NextClassCardState();
}

class _NextClassCardState extends State<NextClassCard> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => _buildCard(context),
    );
  }

  Widget _buildCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final next = _findNext(_now);

    String title;
    String name;
    String detail;
    String time;
    IconData icon = Icons.schedule_rounded;

    if (next == null) {
      title = 'Sıradaki ders';
      name = appState.selectedCourses.isEmpty
          ? 'Henüz ders seçmedin'
          : 'Saati girilmiş ders yok';
      detail = appState.selectedCourses.isEmpty
          ? 'Ders Havuzu\'ndan ders ekle'
          : 'Program ekranından ders saati ekle';
      time = '';
      icon = Icons.event_available_rounded;
    } else {
      final running = !next.start.isAfter(_now);
      final info = appState.infoOf(next.course.code);
      final room = info.room.isEmpty ? '' : 'Sınıf ${info.room} • ';
      name = next.course.name;
      if (running) {
        title = 'Şu an derste';
        detail = '$room${fmtMin(next.session.end)}\'da biter';
        time = '${_duration(next.end.difference(_now))} kaldı';
      } else {
        title = 'Sıradaki ders • ${_dayLabel(_now, next.start)}';
        detail = '$room${next.session.timeText}';
        time = '${_duration(next.start.difference(_now))} sonra';
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: scheme.onPrimaryContainer.withAlpha(200),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onPrimaryContainer.withAlpha(200),
                  ),
                ),
              ],
            ),
          ),
          if (time.isNotEmpty) ...[
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 96),
              child: Text(
                time,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: scheme.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

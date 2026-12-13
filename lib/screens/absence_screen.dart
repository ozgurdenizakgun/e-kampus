import 'package:flutter/material.dart';

import '../models/course.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'pool_screen.dart';

class AbsenceScreen extends StatelessWidget {
  const AbsenceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Devamsızlık Takibi')),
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
        icon: Icons.event_busy_rounded,
        title: 'Ders seçilmedi',
        message: 'Devamsızlık takibi için önce Ders Havuzu\'ndan ders seç.',
        buttonText: 'Ders Havuzu',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PoolScreen()),
        ),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final total = courses.fold<int>(
      0,
      (t, c) => t + appState.absenceOf(c.code),
    );
    final risky = courses
        .where((c) => appState.absenceOf(c.code) >= absenceLimit)
        .length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Expanded(child: _summary('$total', 'Toplam devamsızlık')),
              Expanded(child: _summary('$risky', 'Sınırda / aşan ders')),
              Expanded(child: _summary('$absenceLimit', 'Ders başı sınır')),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Girmediğin her ders için + bas ($weekCount haftalık dönem). '
          'Sayaçlar telefonda saklanır.',
          style: const TextStyle(color: Colors.black54, fontSize: 13),
        ),
        const SizedBox(height: 16),
        for (final c in courses) ...[
          _AbsenceCard(course: c),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _summary(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white.withAlpha(210), fontSize: 11),
        ),
      ],
    );
  }
}

class _AbsenceCard extends StatelessWidget {
  final Course course;

  const _AbsenceCard({required this.course});

  @override
  Widget build(BuildContext context) {
    final count = appState.absenceOf(course.code);

    final Color color;
    final String status;
    if (count > absenceLimit) {
      color = Colors.red.shade700;
      status = 'Sınır aşıldı! Devamsızlıktan kalma riski var.';
    } else if (count == absenceLimit) {
      color = Colors.red.shade600;
      status = 'Son hakkını kullandın, bir daha kaçırma.';
    } else if (count == absenceLimit - 1) {
      color = Colors.orange.shade800;
      status = 'Dikkat: 1 hakkın kaldı.';
    } else {
      color = Colors.green.shade700;
      status = 'Kalan hak: ${absenceLimit - count}';
    }

    return SoftCard(
      borderColor: count >= absenceLimit ? color : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      course.code,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.outlined(
                tooltip: 'Azalt',
                onPressed: count > 0
                    ? () => appState.changeAbsence(course.code, -1)
                    : null,
                icon: const Icon(Icons.remove),
              ),
              SizedBox(
                width: 40,
                child: Text(
                  '$count',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
              IconButton.filled(
                tooltip: 'Arttır',
                onPressed: () => appState.changeAbsence(course.code, 1),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (count / absenceLimit).clamp(0.0, 1.0).toDouble(),
              minHeight: 8,
              color: color,
              backgroundColor: Colors.grey.withAlpha(40),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            status,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../utils.dart';
import '../widgets/common.dart';
import '../widgets/next_class_card.dart';
import 'absence_screen.dart';
import 'gno_screen.dart';
import 'pool_screen.dart';
import 'schedule_screen.dart';

class _MenuItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Widget Function() builder;

  const _MenuItem(
      this.title, this.subtitle, this.icon, this.color, this.builder);
}

final _menu = <_MenuItem>[
  _MenuItem('Ders Programı', 'Haftalık planın', Icons.calendar_month_rounded,
      Colors.orange, () => const ScheduleScreen()),
  _MenuItem('Dönemler / GANO', 'Tüm derslerin ve notların',
      Icons.calculate_rounded, Colors.green, () => const GnoScreen()),
  _MenuItem('Devamsızlık', 'Hakkını takip et', Icons.event_busy_rounded,
      Colors.deepOrange, () => const AbsenceScreen()),
  _MenuItem('Ders Havuzu', 'Dersleri seç', Icons.library_add_rounded,
      Colors.purple, () => const PoolScreen()),
];

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('E-Kampüs')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListenableBuilder(
              listenable: appState,
              builder: (context, _) => _SummaryCard(),
            ),
            const SizedBox(height: 16),
            const NextClassCard(),
            ListenableBuilder(
              listenable: appState,
              builder: (context, _) {
                if (appState.selectedCourses.isNotEmpty) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: SoftCard(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PoolScreen()),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.rocket_launch_rounded, size: 32),
                        SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'Başlamak için Ders Havuzu\'ndan bu dönem alacağın dersleri seç.',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            const Text(
              'Hızlı Erişim',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Column(
              children: [
                for (var i = 0; i < _menu.length; i += 2) ...[
                  if (i > 0) const SizedBox(height: 14),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _MenuCard(item: _menu[i])),
                        const SizedBox(width: 14),
                        Expanded(child: _MenuCard(item: _menu[i + 1])),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 32),
            const Center(
              child: Text(
                'YAL Studio',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                  color: Colors.black45,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final count = appState.selectedCourses.length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary,
            Color.alphaBlend(Colors.black.withAlpha(80), scheme.primary),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            appState.activeTerm.label,
            style: TextStyle(color: Colors.white.withAlpha(210), fontSize: 14),
          ),
          const SizedBox(height: 2),
          Text(
            count == 0 ? 'Henüz ders seçilmedi' : '$count ders seçili',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _Chip(fmtNum(appState.totalCredits), 'Kredi'),
              const SizedBox(width: 10),
              _Chip(fmtNum(appState.totalEcts), 'AKTS'),
              const SizedBox(width: 10),
              _Chip(appState.gpa.text, 'GANO'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String value;
  final String label;

  const _Chip(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(36),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style:
                  TextStyle(color: Colors.white.withAlpha(210), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final _MenuItem item;

  const _MenuCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => item.builder()),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: item.color.withAlpha(30),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(item.icon, size: 28, color: item.color),
          ),
          const SizedBox(height: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.subtitle,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

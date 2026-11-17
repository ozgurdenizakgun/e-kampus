import 'package:flutter/material.dart';

import '../models/course.dart';
import '../state/app_state.dart';
import '../utils.dart';

/// Bir dersin hoca, sınıf ve haftalık saat bilgilerini düzenleme penceresi.
Future<void> showCourseEditor(BuildContext context, Course course) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _CourseEditor(course: course),
  );
}

class _CourseEditor extends StatefulWidget {
  final Course course;

  const _CourseEditor({required this.course});

  @override
  State<_CourseEditor> createState() => _CourseEditorState();
}

class _CourseEditorState extends State<_CourseEditor> {
  late final TextEditingController _instructor;
  late final TextEditingController _room;
  late List<Session> _sessions;

  @override
  void initState() {
    super.initState();
    final info = appState.infoOf(widget.course.code);
    _instructor = TextEditingController(text: info.instructor);
    _room = TextEditingController(text: info.room);
    _sessions = List<Session>.of(info.sessions);
  }

  @override
  void dispose() {
    _instructor.dispose();
    _room.dispose();
    super.dispose();
  }

  Future<void> _pickTime(int index, bool isStart) async {
    final s = _sessions[index];
    final initial = isStart ? s.start : s.end;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null || !mounted) return;
    final m = t.hour * 60 + t.minute;
    setState(() {
      _sessions[index] = isStart
          ? Session(day: s.day, start: m, end: s.end)
          : Session(day: s.day, start: s.start, end: m);
    });
  }

  void _save() {
    for (final s in _sessions) {
      if (s.end <= s.start) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bitiş saati başlangıçtan sonra olmalı.')),
        );
        return;
      }
    }
    appState.setInfo(
      widget.course.code,
      CourseInfo(
        instructor: _instructor.text.trim(),
        room: _room.text.trim(),
        sessions: _sessions,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.course.name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            Text(
              widget.course.code,
              style: const TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _instructor,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Hoca',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _room,
              decoration: const InputDecoration(
                labelText: 'Sınıf / Lab',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Haftalık ders saatleri',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < _sessions.length; i++) _sessionRow(i),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(
                  () => _sessions.add(Session.hm(1, 9, 0, 11, 45)),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Saat ekle'),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(onPressed: _save, child: const Text('Kaydet')),
          ],
        ),
      ),
    );
  }

  Widget _sessionRow(int i) {
    final s = _sessions[i];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: DropdownButton<int>(
              value: s.day,
              isExpanded: true,
              items: [
                for (var d = 1; d <= 7; d++)
                  DropdownMenuItem(value: d, child: Text(dayNames[d])),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(
                  () => _sessions[i] = Session(day: v, start: s.start, end: s.end),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: OutlinedButton(
              onPressed: () => _pickTime(i, true),
              child: Text(fmtMin(s.start)),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 2,
            child: OutlinedButton(
              onPressed: () => _pickTime(i, false),
              child: Text(fmtMin(s.end)),
            ),
          ),
          IconButton(
            tooltip: 'Sil',
            onPressed: () => setState(() => _sessions.removeAt(i)),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}

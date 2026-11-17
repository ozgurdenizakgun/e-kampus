import 'package:flutter/material.dart';

import '../models/course.dart';
import '../state/app_state.dart';
import '../utils.dart';

/// Bir dersin gerçek vize, final ve harf notunu girme penceresi.
Future<void> showScoreDialog(BuildContext context, Course course,
    {String? termId}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ScoreDialog(course: course, termId: termId),
  );
}

class _ScoreDialog extends StatefulWidget {
  final Course course;

  final String? termId;
  const _ScoreDialog({required this.course, this.termId});

  @override
  State<_ScoreDialog> createState() => _ScoreDialogState();
}

class _ScoreDialogState extends State<_ScoreDialog> {
  late final TextEditingController _midterm;
  late final TextEditingController _final;
  String? _letter;

  @override
  void initState() {
    super.initState();
    final s = appState.scoreOf(widget.course.code, termId: widget.termId);
    _midterm = TextEditingController(
      text: s?.midterm == null ? '' : fmtNum(s!.midterm!),
    );
    _final = TextEditingController(
      text: s?.finalExam == null ? '' : fmtNum(s!.finalExam!),
    );
    _letter = s?.letter;
  }

  @override
  void dispose() {
    _midterm.dispose();
    _final.dispose();
    super.dispose();
  }

  /// Boş = null, geçersiz = hata. Sonuç (değer, geçerliMi) olarak döner.
  (double?, bool) _parse(TextEditingController c) {
    final t = c.text.trim().replaceAll(',', '.');
    if (t.isEmpty) return (null, true);
    final v = double.tryParse(t);
    if (v == null || !v.isFinite || v < 0 || v > 100) return (null, false);
    return (v, true);
  }

  void _save() {
    final (mid, midOk) = _parse(_midterm);
    final (fin, finOk) = _parse(_final);
    if (!midOk || !finOk) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notlar 0 ile 100 arasında olmalı.')),
      );
      return;
    }
    appState.setScore(
      widget.course.code,
      CourseScore(midterm: mid, finalExam: fin, letter: _letter),
      termId: widget.termId,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.course.name),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _midterm,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Vize (0-100)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _final,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Final (0-100)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Harf notu',
                border: OutlineInputBorder(),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String?>(
                  value: _letter,
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Henüz açıklanmadı'),
                    ),
                    for (final g in gradeLetters)
                      DropdownMenuItem<String?>(value: g, child: Text(g)),
                  ],
                  onChanged: (v) => setState(() => _letter = v),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'GANO harf notundan hesaplanır. Vize/final tek başına ortalamaya katılmaz; GANO dışı işaretlenen dersler hariç tutulur.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        FilledButton(onPressed: _save, child: const Text('Kaydet')),
      ],
    );
  }
}

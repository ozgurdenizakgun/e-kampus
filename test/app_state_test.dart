import 'dart:convert';

import 'package:ekampus/data/catalog.dart';
import 'package:ekampus/models/course.dart';
import 'package:ekampus/models/transcript.dart';
import 'package:ekampus/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    catalog.byCode = {'MAT101': transcriptCourse('MAT101', 'Matematik', 3, 5)};
  });

  test('Yeni kullanıcı boş başlar; dönemler ve ayarlar yeniden yüklenir',
      () async {
    final s = AppState();
    await s.load();
    expect(s.selectedCourses, isEmpty);
    final current = s.activeTerm.id;
    final old = s.addTerm(2020, 0);
    s.putCourse(old, catalog.byCode['MAT101']!);
    s.setScore('MAT101', const CourseScore(letter: 'AA'), termId: old);
    s.putCourse(current, catalog.byCode['MAT101']!);
    s.setScore('MAT101', const CourseScore(letter: 'CC'));
    expect(s.gpa.average, 2);
    expect(s.termGpa(old).average, 4);
    s.setCalculation(ects: true, policy: RepeatPolicy.highest);
    await s.retrySave();
    final restored = AppState();
    await restored.load();
    expect(restored.gpa.average, 4);
    expect(restored.useEcts, true);
    expect(restored.activeTerm.id, current);
    expect(restored.terms.length, 2);
  });

  test(
      'v3 notları, saatleri ve özet yedeği taşınır; CC tahmini gerçek nota dönüşmez',
      () async {
    final raw = jsonEncode({
      'selected': ['MAT101', 'ESKI101'],
      'grades': {'MAT101': 'CC'},
      'scores': {
        'MAT101': {'h': 'BA'}
      },
      'absences': {'MAT101': 2},
      'info': {
        'MAT101': {'i': 'Hoca', 'r': 'A', 's': []}
      },
      'prevPoints': 120,
      'prevCredits': 60,
    });
    SharedPreferences.setMockInitialValues({'v3_state': raw});
    final s = AppState();
    await s.load();
    expect(s.gpa.average, 3.5);
    expect(s.absenceOf('MAT101'), 2);
    expect(s.infoOf('MAT101').instructor, 'Hoca');
    expect(s.activeTerm.courses.containsKey('ESKI101'), true);
    expect(s.legacySummary!['prevPoints'], 120);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('v3_state'), raw);
    s.setScore('MAT101', const CourseScore());
    expect(s.gpa.average, isNull);
  });

  test('Dönem düzenleme, silme ve ders adı/kodu değişimi tutarlıdır', () async {
    final s = AppState();
    await s.load();
    final id = s.activeTerm.id;
    s.putCourse(id, catalog.byCode['MAT101']!);
    s.setScore('MAT101', const CourseScore(letter: 'AA'));
    s.changeAbsence('MAT101', 1);
    s.putCourse(id, transcriptCourse('MAT102', 'Matematik', 4, 6),
        oldCode: 'MAT101');
    expect(s.scoreOf('MAT102')!.letter, 'AA');
    expect(s.absenceOf('MAT102'), 1);
    expect(s.activeTerm.courses.containsKey('MAT101'), false);
    expect(() => s.putCourse(id, transcriptCourse('MAT102', 'Tekrar', 4, 6)),
        throwsArgumentError);
    final renamed = s.editTerm(id, 2019, 1);
    expect(s.activeTerm.id, renamed);
    expect(s.gpa.average, 4);
    expect(() => s.deleteTerm(renamed), throwsStateError);
    final other = s.addTerm(2020, 0);
    s.deleteTerm(renamed);
    expect(s.activeTerm.id, other);
    expect(s.gpa.average, isNull);
  });

  test('Bozuk v4 veri üzerine yazılmaz', () async {
    SharedPreferences.setMockInitialValues({'v4_transcript': '{bad'});
    final s = AppState();
    await expectLater(s.load(), throwsFormatException);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('v4_transcript'), '{bad');
  });
}

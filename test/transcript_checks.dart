// Harici paket gerekmez: dart run test/transcript_checks.dart
// ignore_for_file: avoid_relative_lib_imports
import 'dart:convert';
import 'dart:io';
import '../lib/models/course.dart';
import '../lib/models/transcript.dart';

int passed = 0;
void check(String name, bool condition) {
  if (!condition) throw StateError('BAŞARISIZ: $name');
  passed++;
  stdout.writeln('OK: $name');
}

bool near(double? value, double expected) =>
    value != null && (value - expected).abs() < 1e-10;
void add(AcademicTerm t, String code, double credit, String? letter,
    {double? ects}) {
  final c = transcriptCourse(code, code, credit, ects ?? credit);
  t.courses[c.code] = c;
  t.scores[c.code] = CourseScore(letter: letter);
}

void main() {
  final fall = AcademicTerm(year: 2024, season: 0);
  final spring = AcademicTerm(year: 2024, season: 1);
  check('Boş transkript 0.00 yerine boş sonuç verir',
      calculateGpa([fall]).average == null);
  add(fall, 'MAT101', 3, 'AA', ects: 6);
  add(fall, 'FIZ101', 2, 'FF', ects: 2);
  add(fall, 'NOTSUZ', 8, null);
  check('FF paydaya girer, açıklanmayan not girmez',
      near(calculateGpa([fall]).average, 2.4));
  check('AKTS ağırlığı ayrıca hesaplanır',
      near(calculateGpa([fall], useEcts: true).average, 3));
  add(spring, 'MAT101', 4, 'CC', ects: 5);
  add(spring, 'FIZ101', 2, null);
  check('Son açıklanan not önceki puanı ve krediyi değiştirir',
      near(calculateGpa([fall, spring]).average, 8 / 6));
  check('Liste sırası değil akademik dönem sırası kullanılır',
      near(calculateGpa([spring, fall]).average, 8 / 6));
  check(
      'En yüksek not kuralı eski AA notunu korur',
      near(calculateGpa([fall, spring], policy: RepeatPolicy.highest).average,
          2.4));
  check(
      'Tüm denemeler kuralında her dönem hesaba katılır',
      near(calculateGpa([fall, spring], policy: RepeatPolicy.all).average,
          20 / 9));
  check('DNO yalnızca o dönemin derslerini kullanır',
      near(calculateGpa([spring], policy: RepeatPolicy.all).average, 2));
  add(spring, 'FIZ101', 2, 'BB');
  check('Tekrarlanan FF yerine yeni not gelir',
      near(calculateGpa([fall, spring]).average, 14 / 6));
  add(spring, 'SIFIR', 0, 'AA', ects: 0);
  check('Sıfır kredi paydaya ve ders sayısına girmez',
      calculateGpa([fall, spring]).count == 2);
  spring.excluded.add('MAT101');
  check('GANO dışı tekrar eski geçerli notu silmez',
      near(calculateGpa([fall, spring]).average, 18 / 5));
  spring.excluded.add('FIZ101');
  check('Muaf dersler dönem ortalamasına katılmaz',
      calculateGpa([spring]).average == null);
  spring.excluded.clear();
  add(spring, ' mat101 ', 4, 'BA');
  check('Kod normalizasyonu aynı dersin kopyasını oluşturmaz',
      spring.courses.length == 3);
  spring.info['MAT101'] = CourseInfo(
      instructor: 'Örnek', room: 'A1', sessions: [Session.hm(2, 9, 0, 11, 0)]);
  spring.absences['MAT101'] = 2;
  spring.predictions['MAT101'] = 'AA';
  spring.excluded.add('SIFIR');
  final restored = AcademicTerm.fromJson(
      jsonDecode(jsonEncode(spring.toJson())) as Map<String, dynamic>);
  check(
      'JSON kayıt-yükleme notu ve krediyi korur',
      restored.scores['MAT101']!.letter == 'BA' &&
          restored.courses['MAT101']!.credit == 4);
  check(
      'JSON kayıt-yükleme saat, devamsızlık ve muafiyeti korur',
      restored.info['MAT101']!.sessions.single.day == 2 &&
          restored.absences['MAT101'] == 2 &&
          restored.excluded.contains('SIFIR'));
  check('Dönemler birbirinin notunu değiştirmez',
      fall.scores['MAT101']!.letter == 'AA');
  final onlyFail = AcademicTerm(year: 2025, season: 0);
  add(onlyFail, 'FF', 3, 'FF');
  check('Sadece FF varsa sonuç gerçekten 0.00 olur',
      calculateGpa([onlyFail]).text == '0.00');
  var invalid = false;
  try {
    validateCourse(transcriptCourse('BAD', 'BAD', double.nan, 3));
  } catch (_) {
    invalid = true;
  }
  check('NaN kredi reddedilir', invalid);
  add(onlyFail, 'UNSUPPORTED', 3, 'MU');
  check('Katsayısı olmayan harf başarısız sayılmaz',
      calculateGpa([onlyFail]).credits == 3);
  stdout.writeln('$passed kontrol geçti.');
}

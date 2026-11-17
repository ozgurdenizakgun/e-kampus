import '../utils.dart';
import 'course.dart';

String courseKey(String code) => code.trim().toUpperCase();

enum RepeatPolicy { latest, highest, all }

/// Bir döneme ait bağımsız kayıt. Ders kredileri katalog değişse de korunur.
class AcademicTerm {
  final String id;
  final int year;
  final int season; // 0 Güz, 1 Bahar, 2 Yaz; akademik yılın başlangıç yılı
  final Map<String, Course> courses;
  final Map<String, CourseScore> scores;
  final Map<String, CourseInfo> info;
  final Map<String, int> absences;
  final Map<String, String> predictions;
  final Set<String> excluded;

  AcademicTerm({
    required this.year,
    required this.season,
    Map<String, Course>? courses,
    Map<String, CourseScore>? scores,
    Map<String, CourseInfo>? info,
    Map<String, int>? absences,
    Map<String, String>? predictions,
    Set<String>? excluded,
  })  : id = '$year-$season',
        courses = courses ?? {},
        scores = scores ?? {},
        info = info ?? {},
        absences = absences ?? {},
        predictions = predictions ?? {},
        excluded = excluded ?? {};

  String get label => '$year–${year + 1} ${['Güz', 'Bahar', 'Yaz'][season]}';
  int get order => year * 3 + season;

  Map<String, dynamic> toJson() => {
        'year': year,
        'season': season,
        'courses': courses.values
            .map((c) => {
                  'c': c.code,
                  'n': c.name,
                  'k': c.credit,
                  'a': c.ects,
                  'l': c.lang,
                  'p': c.programs,
                })
            .toList(),
        'scores': scores.map((k, v) => MapEntry(k, v.toJson())),
        'info': info.map((k, v) => MapEntry(k, v.toJson())),
        'absences': absences,
        'predictions': predictions,
        'excluded': excluded.toList(),
      };

  factory AcademicTerm.fromJson(Map<String, dynamic> j) {
    final year = (j['year'] as num).toInt();
    final season = (j['season'] as num).toInt();
    if (year < 1900 || year > 2200 || season < 0 || season > 2) {
      throw const FormatException('Geçersiz dönem');
    }
    final t = AcademicTerm(year: year, season: season);
    for (final row in j['courses'] as List<dynamic>) {
      final c = Course.fromJson(Map<String, dynamic>.from(row as Map));
      validateCourse(c);
      t.courses[courseKey(c.code)] = c;
    }
    (j['scores'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
      t.scores[k] = CourseScore.fromJson(Map<String, dynamic>.from(v as Map));
    });
    (j['info'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
      t.info[k] = CourseInfo.fromJson(Map<String, dynamic>.from(v as Map));
    });
    (j['absences'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
      t.absences[k] = (v as num).toInt();
    });
    t.predictions
        .addAll(Map<String, String>.from(j['predictions'] as Map? ?? {}));
    t.excluded.addAll((j['excluded'] as List<dynamic>? ?? []).cast<String>());
    return t;
  }
}

void validateCourse(Course c) {
  if (c.code.trim().isEmpty ||
      c.name.trim().isEmpty ||
      !c.credit.isFinite ||
      c.credit < 0 ||
      !c.ects.isFinite ||
      c.ects < 0) {
    throw ArgumentError(
        'Ders kodu/adı dolu; kredi ve AKTS sonlu ve negatif olmayan sayılar olmalı.');
  }
}

Course transcriptCourse(String code, String name, double credit, double ects) =>
    Course(
        code: courseKey(code),
        name: name.trim(),
        credit: credit,
        ects: ects,
        lang: '',
        programs: const [],
        search: fold('$code $name'));

class GpaResult {
  final double points;
  final double credits;
  final int count;
  const GpaResult(this.points, this.credits, this.count);
  double? get average => credits > 0 ? points / credits : null;
  String get text => average?.toStringAsFixed(2) ?? '—';
}

/// Notu açıklanmayan ve muaf/GANO dışı dersler paydaya da girmez.
/// Tekrar politikası yalnızca GANO içindir; DNO tüm dönem denemelerini içerir.
GpaResult calculateGpa(
  Iterable<AcademicTerm> terms, {
  bool useEcts = false,
  RepeatPolicy policy = RepeatPolicy.latest,
}) {
  final sorted = terms.toList()..sort((a, b) => a.order.compareTo(b.order));
  final attempts = <String, ({double weight, double point})>{};
  for (final term in sorted) {
    for (final entry in term.courses.entries) {
      final code = entry.key;
      if (term.excluded.contains(code)) continue;
      final point = gradePoints[term.scores[code]?.letter];
      if (point == null) continue;
      final c = entry.value;
      final weight = useEcts ? c.ects : c.credit;
      if (!weight.isFinite || weight <= 0) continue;
      final key =
          policy == RepeatPolicy.all ? '${term.id}:$code' : courseKey(code);
      final old = attempts[key];
      if (policy == RepeatPolicy.highest && old != null && old.point > point) {
        continue;
      }
      attempts[key] = (weight: weight, point: point);
    }
  }
  var credits = 0.0;
  var points = 0.0;
  for (final a in attempts.values) {
    credits += a.weight;
    points += a.weight * a.point;
  }
  return GpaResult(points, credits, attempts.length);
}

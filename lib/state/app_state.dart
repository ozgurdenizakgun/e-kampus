import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/catalog.dart';
import '../models/course.dart';
import '../models/transcript.dart';

const int weekCount = 14;
const int absenceLimit = 4;
const _storageKey = 'v4_transcript';
final AppState appState = AppState();

class AppState extends ChangeNotifier {
  SharedPreferences? _prefs;
  final List<AcademicTerm> _terms = [];
  late String _activeId;
  bool useEcts = false;
  RepeatPolicy repeatPolicy = RepeatPolicy.latest;
  Map<String, dynamic>? legacySummary;
  String? storageError;
  Future<void>? _pendingSave;

  List<AcademicTerm> get terms => List.unmodifiable(
      _terms.toList()..sort((a, b) => a.order.compareTo(b.order)));
  AcademicTerm get activeTerm => term(_activeId);
  AcademicTerm term(String id) => _terms.firstWhere((t) => t.id == id);
  List<String> get _selected => activeTerm.courses.keys.toList();
  Map<String, CourseInfo> get _info => activeTerm.info;
  Map<String, int> get _absences => activeTerm.absences;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_storageKey);
    if (raw != null) {
      // Hatalı kayıt üstüne boş veri yazılmaz; açılışta hata gösterilir.
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final restored = (j['terms'] as List<dynamic>)
          .map(
              (v) => AcademicTerm.fromJson(Map<String, dynamic>.from(v as Map)))
          .toList();
      if (restored.isEmpty ||
          restored.map((t) => t.id).toSet().length != restored.length) {
        throw const FormatException('Dönem kayıtları okunamadı.');
      }
      _terms
        ..clear()
        ..addAll(restored);
      _activeId = j['activeId'] as String;
      term(_activeId);
      useEcts = j['useEcts'] == true;
      repeatPolicy = RepeatPolicy.values.firstWhere(
          (p) => p.name == j['repeatPolicy'],
          orElse: () => RepeatPolicy.latest);
      legacySummary = j['legacySummary'] as Map<String, dynamic>?;
      return;
    }
    final now = DateTime.now();
    final t = AcademicTerm(
        year: now.month >= 9 ? now.year : now.year - 1,
        season:
            now.month >= 9 || now.month == 1 ? 0 : (now.month >= 7 ? 2 : 1));
    _terms
      ..clear()
      ..add(t);
    _activeId = t.id;
    final old = _prefs!.getString('v3_state');
    if (old != null) {
      final j = jsonDecode(old) as Map<String, dynamic>;
      for (final code
          in (j['selected'] as List<dynamic>? ?? []).cast<String>()) {
        final c = catalog.byCode[code];
        // Katalogdan kaldırılan dersin kodunu ve notunu kaybetme.
        t.courses[courseKey(code)] = c ?? transcriptCourse(code, code, 0, 0);
      }
      (j['scores'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
        t.scores[courseKey(k)] =
            CourseScore.fromJson(Map<String, dynamic>.from(v as Map));
      });
      (j['info'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
        t.info[courseKey(k)] =
            CourseInfo.fromJson(Map<String, dynamic>.from(v as Map));
      });
      (j['absences'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
        t.absences[courseKey(k)] = (v as num).toInt();
      });
      (j['grades'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
        t.predictions[courseKey(k)] = v as String;
      });
      legacySummary = {
        'prevPoints': j['prevPoints'] ?? 0,
        'prevCredits': j['prevCredits'] ?? 0,
        'retakeCredits': j['retakeCredits'] ?? 0,
        'targetGpa': j['targetGpa'] ?? 2,
      };
    }
    await _save(); // v3_state yedek olarak aynen bırakılır.
  }

  Future<void> _save() {
    final encoded = jsonEncode({
      'terms': _terms.map((t) => t.toJson()).toList(),
      'activeId': _activeId,
      'useEcts': useEcts,
      'repeatPolicy': repeatPolicy.name,
      'legacySummary': legacySummary,
    });
    // Hızlı düzenlemeler eski kaydın yenisinin üstüne yazmasına yol açmaz.
    final previous = _pendingSave;
    late final Future<void> saving;
    saving = (previous ?? Future<void>.value()).then((_) async {
      try {
        final p = _prefs;
        if (p != null && !await p.setString(_storageKey, encoded)) {
          throw StateError('Kayıt yazılamadı');
        }
        if (storageError != null) {
          storageError = null;
          notifyListeners();
        }
      } catch (_) {
        storageError =
            'Değişiklikler cihazına kaydedilemedi. Tekrar kaydetmeyi dene.';
        notifyListeners();
      }
    }).whenComplete(() {
      if (identical(_pendingSave, saving)) _pendingSave = null;
    });
    _pendingSave = saving;
    return saving;
  }

  Future<void> retrySave() => _save();
  void _changed() {
    notifyListeners();
    _save();
  }

  String addTerm(int year, int season) {
    if (year < 1900 || year > 2200 || season < 0 || season > 2) {
      throw ArgumentError('Geçersiz dönem');
    }
    final t = AcademicTerm(year: year, season: season);
    if (_terms.any((e) => e.id == t.id)) {
      throw ArgumentError('Bu dönem zaten var.');
    }
    _terms.add(t);
    _changed();
    return t.id;
  }

  String editTerm(String id, int year, int season) {
    final old = term(id);
    final newId = '$year-$season';
    if (newId != id && _terms.any((t) => t.id == newId)) {
      throw ArgumentError('Bu dönem zaten var.');
    }
    final data = old.toJson()
      ..['year'] = year
      ..['season'] = season;
    final replacement = AcademicTerm.fromJson(data);
    _terms[_terms.indexOf(old)] = replacement;
    if (_activeId == id) _activeId = replacement.id;
    _changed();
    return replacement.id;
  }

  void setActiveTerm(String id) {
    term(id);
    _activeId = id;
    _changed();
  }

  void deleteTerm(String id) {
    if (_terms.length <= 1) throw StateError('En az bir dönem kalmalı.');
    term(id);
    _terms.removeWhere((t) => t.id == id);
    if (_activeId == id) _activeId = terms.last.id;
    _changed();
  }

  void putCourse(String termId, Course course, {String? oldCode}) {
    validateCourse(course);
    final t = term(termId);
    final key = courseKey(course.code);
    if (t.courses.containsKey(key) && courseKey(oldCode ?? '') != key) {
      throw ArgumentError('Bu ders bu dönemde zaten var.');
    }
    if (oldCode != null && courseKey(oldCode) != key) {
      final old = courseKey(oldCode);
      final score = t.scores.remove(old);
      final info = t.info.remove(old);
      final absence = t.absences.remove(old);
      final prediction = t.predictions.remove(old);
      if (score != null) t.scores[key] = score;
      if (info != null) t.info[key] = info;
      if (absence != null) t.absences[key] = absence;
      if (prediction != null) t.predictions[key] = prediction;
      if (t.excluded.remove(old)) t.excluded.add(key);
      t.courses.remove(old);
    }
    t.courses[key] = course;
    _changed();
  }

  void removeCourse(String termId, String code) {
    final t = term(termId);
    final key = courseKey(code);
    t.courses.remove(key);
    t.scores.remove(key);
    t.info.remove(key);
    t.absences.remove(key);
    t.predictions.remove(key);
    t.excluded.remove(key);
    _changed();
  }

  void excludeCourse(String termId, String code, bool exclude) {
    final t = term(termId);
    if (exclude) {
      t.excluded.add(courseKey(code));
    } else {
      t.excluded.remove(courseKey(code));
    }
    _changed();
  }

  void setCalculation({required bool ects, required RepeatPolicy policy}) {
    useEcts = ects;
    repeatPolicy = policy;
    _changed();
  }

  GpaResult get gpa =>
      calculateGpa(terms, useEcts: useEcts, policy: repeatPolicy);
  GpaResult termGpa(String id) =>
      calculateGpa([term(id)], useEcts: useEcts, policy: RepeatPolicy.all);
  GpaResult cumulativeGpa(String id) =>
      calculateGpa(terms.where((t) => t.order <= term(id).order),
          useEcts: useEcts, policy: repeatPolicy);

  CourseScore? scoreOf(String code, {String? termId}) =>
      (termId == null ? activeTerm : term(termId)).scores[courseKey(code)];
  bool hasRealGrade(String code) =>
      gradePoints.containsKey(scoreOf(code)?.letter);
  int get realGradeCount =>
      selectedCourses.where((c) => hasRealGrade(c.code)).length;
  void setScore(String code, CourseScore score, {String? termId}) {
    final t = termId == null ? activeTerm : term(termId);
    final key = courseKey(code);
    if (!t.courses.containsKey(key)) throw ArgumentError('Ders bulunamadı.');
    if (score.letter != null && !gradePoints.containsKey(score.letter)) {
      throw ArgumentError('Geçersiz harf notu');
    }
    for (final value in [score.midterm, score.finalExam]) {
      if (value != null && (!value.isFinite || value < 0 || value > 100)) {
        throw ArgumentError('Not 0–100 arasında olmalı.');
      }
    }
    if (score.isEmpty) {
      t.scores.remove(key);
    } else {
      t.scores[key] = score;
    }
    _changed();
  }

  // ------------------------------------------------------------ ders seçimi

  bool isSelected(String code) => _selected.contains(courseKey(code));

  void toggleCourse(String code) {
    final key = courseKey(code);
    if (activeTerm.courses.containsKey(key)) {
      removeCourse(activeTerm.id, key);
    } else {
      final c = catalog.byCode[code];
      if (c != null) putCourse(activeTerm.id, c);
    }
  }

  List<Course> get selectedCourses => activeTerm.courses.values.toList();

  CourseInfo infoOf(String code) =>
      _info[courseKey(code)] ?? const CourseInfo();

  void setInfo(String code, CourseInfo info) {
    _info[courseKey(code)] = info;
    _changed();
  }

  double get totalCredits =>
      selectedCourses.fold<double>(0, (t, c) => t + c.credit);

  double get totalEcts => selectedCourses.fold<double>(0, (t, c) => t + c.ects);

  /// Saatleri çakışan derslerin kodları.
  Set<String> get conflictCodes {
    final result = <String>{};
    final list = selectedCourses;
    for (var i = 0; i < list.length; i++) {
      for (var j = i + 1; j < list.length; j++) {
        final a = infoOf(list[i].code).sessions;
        final b = infoOf(list[j].code).sessions;
        if (a.any((x) => b.any((y) => x.overlaps(y)))) {
          result
            ..add(list[i].code)
            ..add(list[j].code);
        }
      }
    }
    return result;
  }

  // ------------------------------------------------------------ devamsızlık

  int absenceOf(String code) => _absences[courseKey(code)] ?? 0;

  void changeAbsence(String code, int delta) {
    _absences[courseKey(code)] =
        (absenceOf(code) + delta).clamp(0, weekCount).toInt();
    _changed();
  }
}

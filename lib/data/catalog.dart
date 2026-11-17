import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/course.dart';

final Catalog catalog = Catalog();

/// assets/courses.json dosyasından okunan üniversite ders havuzu.
class Catalog {
  List<Course> courses = [];
  List<Program> programs = [];
  Map<String, Course> byCode = {};
  final Set<String> _variantCodes = {};

  Future<void> load() async {
    final raw = await rootBundle.loadString('assets/courses.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    programs = (data['programs'] as List<dynamic>)
        .map((e) => Program.fromJson(e as List<dynamic>))
        .toList();
    courses = (data['courses'] as List<dynamic>)
        .map((e) => Course.fromJson(e as Map<String, dynamic>))
        .toList();
    byCode = {};
    _variantCodes.clear();
    for (final course in courses) {
      if (byCode.containsKey(course.code)) {
        _variantCodes.add(course.code);
      }
      byCode.putIfAbsent(course.code, () => course);
    }
  }

  String programSummary(Course course) {
    if (!_variantCodes.contains(course.code)) return '';
    final names = course.programs
        .where((index) => index >= 0 && index < programs.length)
        .map((index) => programs[index].name)
        .toList();
    final firstNames = names.take(2).join(', ');
    final remaining = names.length - 2;
    return remaining > 0 ? '$firstNames (+$remaining program)' : firstNames;
  }

  /// Açılışta program filtresi yok: tüm üniversite dersleri görünür.
  int? get defaultProgram => null;
}

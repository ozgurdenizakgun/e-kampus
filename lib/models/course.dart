import '../utils.dart';

const dayNames = [
  '',
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar',
];

const gradeLetters = ['AA', 'BA', 'BB', 'CB', 'CC', 'DC', 'DD', 'FF'];

const gradePoints = <String, double>{
  'AA': 4.0,
  'BA': 3.5,
  'BB': 3.0,
  'CB': 2.5,
  'CC': 2.0,
  'DC': 1.5,
  'DD': 1.0,
  'FF': 0.0,
};

class Program {
  final String name;
  final String level;

  const Program(this.name, this.level);

  factory Program.fromJson(List<dynamic> j) =>
      Program(j[0] as String, j[1] as String);
}

/// Bir dersin katalogdaki adı, kredi değerleri ve bağlı olduğu programlar.
class Course {
  final String code;
  final String name;
  final double credit;
  final double ects;
  final String lang;
  final List<int> programs;
  final String search;

  Course({
    required this.code,
    required this.name,
    required this.credit,
    required this.ects,
    required this.lang,
    required this.programs,
    required this.search,
  });

  factory Course.fromJson(Map<String, dynamic> j) {
    final code = j['c'] as String;
    final name = j['n'] as String;
    return Course(
      code: code,
      name: name,
      credit: (j['k'] as num).toDouble(),
      ects: (j['a'] as num).toDouble(),
      lang: (j['l'] as String?) ?? '',
      programs: (j['p'] as List<dynamic>).map((e) => (e as num).toInt()).toList(),
      search: fold('$code $name'),
    );
  }
}

/// Haftalık bir ders saati (gün + başlangıç/bitiş dakikası).
class Session {
  final int day; // 1 = Pazartesi ... 7 = Pazar
  final int start; // gün içi dakika
  final int end;

  const Session({required this.day, required this.start, required this.end});

  factory Session.hm(int day, int sh, int sm, int eh, int em) =>
      Session(day: day, start: sh * 60 + sm, end: eh * 60 + em);

  String get timeText => '${fmtMin(start)} - ${fmtMin(end)}';

  bool overlaps(Session o) => day == o.day && start < o.end && o.start < end;

  Map<String, dynamic> toJson() => {'d': day, 's': start, 'e': end};

  factory Session.fromJson(Map<String, dynamic> j) => Session(
        day: (j['d'] as num).toInt(),
        start: (j['s'] as num).toInt(),
        end: (j['e'] as num).toInt(),
      );
}

/// Bir dersin gerçek sınav sonuçları ve harf notu.
class CourseScore {
  final double? midterm;
  final double? finalExam;
  final String? letter;

  const CourseScore({this.midterm, this.finalExam, this.letter});

  bool get isEmpty => midterm == null && finalExam == null && letter == null;

  Map<String, dynamic> toJson() => {
        if (midterm != null) 'v': midterm,
        if (finalExam != null) 'f': finalExam,
        if (letter != null) 'h': letter,
      };

  factory CourseScore.fromJson(Map<String, dynamic> j) => CourseScore(
        midterm: (j['v'] as num?)?.toDouble(),
        finalExam: (j['f'] as num?)?.toDouble(),
        letter: j['h'] as String?,
      );
}

/// Öğrencinin bir ders için girdiği kişisel bilgiler (katalogda yok).
class CourseInfo {
  final String instructor;
  final String room;
  final List<Session> sessions;

  const CourseInfo({
    this.instructor = '',
    this.room = '',
    this.sessions = const [],
  });

  Map<String, dynamic> toJson() => {
        'i': instructor,
        'r': room,
        's': sessions.map((s) => s.toJson()).toList(),
      };

  factory CourseInfo.fromJson(Map<String, dynamic> j) => CourseInfo(
        instructor: (j['i'] as String?) ?? '',
        room: (j['r'] as String?) ?? '',
        sessions: ((j['s'] as List<dynamic>?) ?? const [])
            .map((e) => Session.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

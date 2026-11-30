import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../models/course.dart';
import '../models/transcript.dart';
import '../state/app_state.dart';
import '../utils.dart';
import '../widgets/score_dialog.dart';

const _policyLabels = {
  RepeatPolicy.latest: 'Son açıklanan not',
  RepeatPolicy.highest: 'En yüksek not',
  RepeatPolicy.all: 'Tüm denemeler',
};

class GnoScreen extends StatefulWidget {
  const GnoScreen({super.key});
  @override
  State<GnoScreen> createState() => _GnoScreenState();
}

class _GnoScreenState extends State<GnoScreen> {
  String? _viewId;
  AcademicTerm get _term => appState.terms
      .firstWhere((t) => t.id == _viewId, orElse: () => appState.activeTerm);

  Future<void> _addTerm([AcademicTerm? existing]) async {
    final id = await showDialog<String>(
        context: context, builder: (_) => _TermDialog(existing: existing));
    if (id != null && mounted) setState(() => _viewId = id);
  }

  Future<bool> _confirm(String title, String message) async =>
      await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                title: Text(title),
                content: Text(message),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Vazgeç')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Sil')),
                ],
              )) ??
      false;

  Future<void> _deleteTerm(AcademicTerm t) async {
    if (await _confirm('Dönem silinsin mi?',
        '${t.label} dönemindeki tüm dersler, notlar ve devamsızlıklar silinecek.')) {
      appState.deleteTerm(t.id);
      if (mounted) setState(() => _viewId = appState.activeTerm.id);
    }
  }

  Future<void> _addCourse(AcademicTerm t) async {
    final c = await showDialog<Course>(
        context: context, builder: (_) => _CoursePicker(termId: t.id));
    if (c != null) appState.putCourse(t.id, c);
  }

  Future<void> _editCourse(AcademicTerm t, Course c) async {
    final edited = await showDialog<Course>(
        context: context,
        builder: (_) => _CourseDialog(termId: t.id, course: c));
    if (edited != null) appState.putCourse(t.id, edited, oldCode: c.code);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Dönemler ve GANO')),
        body: SafeArea(
            child: ListenableBuilder(
                listenable: appState,
                builder: (context, _) {
                  final t = _term;
                  final gpa = appState.gpa;
                  final dno = appState.termGpa(t.id);
                  final cumulative = appState.cumulativeGpa(t.id);
                  final scheme = Theme.of(context).colorScheme;
                  return ListView(padding: const EdgeInsets.all(16), children: [
                    Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                            color: scheme.primary,
                            borderRadius: BorderRadius.circular(20)),
                        child: Column(children: [
                          Text('Tüm dönemler • GANO',
                              style: TextStyle(color: scheme.onPrimary)),
                          Text(gpa.text,
                              style: TextStyle(
                                  color: scheme.onPrimary,
                                  fontSize: 48,
                                  fontWeight: FontWeight.bold)),
                          Text(
                              '${gpa.count} ders • ${fmtNum(gpa.credits)} ${appState.useEcts ? 'AKTS' : 'kredi'} hesaba katıldı',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: scheme.onPrimary)),
                        ])),
                    const SizedBox(height: 12),
                    const Text(
                        'Yalnızca harf notu girilmiş dersler hesaplanır. Notu açıklanmayan ve GANO dışı dersler ortalamayı düşürmez. Vize/finalden otomatik harf notu üretilmez.'),
                    if (appState.storageError != null)
                      Card(
                          child: ListTile(
                              title: Text(appState.storageError!),
                              trailing: TextButton(
                                  onPressed: appState.retrySave,
                                  child: const Text('Tekrar kaydet')))),
                    if ((appState.legacySummary?['prevCredits'] as num? ?? 0) >
                        0)
                      Card(
                          child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                  'Önceki sürümdeki toplu kayıt: ${appState.legacySummary!['prevPoints']} puan / '
                                  '${appState.legacySummary!['prevCredits']} kredi. Bu özet yedeklendi, '
                                  'yeni hesaba eklenmiyor. Tam GANO için geçmiş derslerini dönemlerine gir. '
                                  'Eski seçili dersler ilk açılıştaki döneme taşındı. '
                                  'Gerekirse Dönemi düzenle ile yılını değiştir.'))),
                    const SizedBox(height: 12),
                    ExpansionTile(
                        title: const Text('Hesaplama ayarları'),
                        subtitle: Text(
                            '${appState.useEcts ? 'AKTS' : 'Yerel kredi'} • ${_policyLabels[appState.repeatPolicy]}'),
                        children: [
                          const Padding(
                              padding: EdgeInsets.all(12),
                              child: Text(
                                  'Transkriptinde kullanılan ağırlığı ve tekrar kuralını seç. '
                                  'Aynı ders kodu farklı dönemlerde tekrar kabul edilir. '
                                  'Farklı kodlu eşdeğer dersleri aynı kodla kaydedebilirsin. '
                                  'Harf katsayıları: AA 4 · BA 3,5 · BB 3 · CB 2,5 · CC 2 · DC 1,5 · DD 1 · FF 0.')),
                          SwitchListTile(
                              title: const Text('AKTS ile ağırlıklandır'),
                              subtitle: const Text(
                                  'Kapalıyken yerel kredi kullanılır.'),
                              value: appState.useEcts,
                              onChanged: (v) => appState.setCalculation(
                                  ects: v, policy: appState.repeatPolicy)),
                          Padding(
                              padding: const EdgeInsets.all(12),
                              child: DropdownButtonFormField<RepeatPolicy>(
                                  initialValue: appState.repeatPolicy,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                      labelText: 'Tekrar alınan dersler'),
                                  items: _policyLabels.entries
                                      .map((e) => DropdownMenuItem(
                                          value: e.key, child: Text(e.value)))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      appState.setCalculation(
                                          ects: appState.useEcts, policy: v);
                                    }
                                  })),
                        ]),
                    const Divider(height: 32),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      FilledButton.icon(
                          onPressed: () => _addTerm(),
                          icon: const Icon(Icons.add),
                          label: const Text('Dönem ekle')),
                      OutlinedButton.icon(
                          onPressed: () => _addTerm(t),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Dönemi düzenle')),
                      if (t.id != appState.activeTerm.id)
                        OutlinedButton.icon(
                            onPressed: () => appState.setActiveTerm(t.id),
                            icon: const Icon(Icons.today),
                            label: const Text('Güncel dönem yap')),
                      if (appState.terms.length > 1)
                        TextButton.icon(
                            onPressed: () => _deleteTerm(t),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Dönemi sil')),
                    ]),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                        key: ValueKey(t.id),
                        initialValue: t.id,
                        isExpanded: true,
                        decoration: const InputDecoration(
                            labelText: 'Görüntülenen dönem',
                            border: OutlineInputBorder()),
                        items: appState.terms.reversed
                            .map((e) => DropdownMenuItem(
                                value: e.id,
                                child: Text(
                                    '${e.label}${e.id == appState.activeTerm.id ? ' • Güncel' : ''}')))
                            .toList(),
                        onChanged: (v) => setState(() => _viewId = v)),
                    const SizedBox(height: 8),
                    Text(
                        'Ders programı ve devamsızlık: ${appState.activeTerm.label}',
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 12),
                    Card(
                        child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Wrap(spacing: 24, runSpacing: 12, children: [
                              Text('Dönem ortalaması: ${dno.text}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              Text(
                                  'Bu dönem sonuna kadar GANO: ${cumulative.text}'),
                              Text(
                                  '${t.courses.length} ders • ${dno.count} notlu ve hesaba katılan ders'),
                            ]))),
                    const SizedBox(height: 8),
                    Align(
                        alignment: Alignment.centerLeft,
                        child: FilledButton.tonalIcon(
                            onPressed: () => _addCourse(t),
                            icon: const Icon(Icons.playlist_add),
                            label: const Text('Bu döneme ders ekle'))),
                    if (t.courses.isEmpty)
                      const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                              'Bu dönem boş. Katalogdan ders seçebilir veya kendi dersini girebilirsin.')),
                    for (final c in t.courses.values) _courseTile(t, c),
                    const SizedBox(height: 24),
                  ]);
                })),
      );

  Widget _courseTile(AcademicTerm t, Course c) {
    final key = courseKey(c.code);
    final score = t.scores[key];
    final excluded = t.excluded.contains(key);
    final weight = appState.useEcts ? c.ects : c.credit;
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(12),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text('${c.code} • ${c.name}',
                        style: const TextStyle(fontWeight: FontWeight.bold))),
                PopupMenuButton<String>(
                    tooltip: 'Ders işlemleri',
                    onSelected: (v) async {
                      if (v == 'edit') {
                        await _editCourse(t, c);
                      } else if (await _confirm('Ders silinsin mi?',
                          '${c.name} ve bu dönemdeki notları silinecek.')) {
                        appState.removeCourse(t.id, c.code);
                      }
                    },
                    itemBuilder: (_) => const [
                          PopupMenuItem(
                              value: 'edit',
                              child: Text('Kod, ad ve kredi düzenle')),
                          PopupMenuItem(
                              value: 'delete', child: Text('Bu dönemden sil')),
                        ]),
              ]),
              Text('${fmtNum(c.credit)} kredi • ${fmtNum(c.ects)} AKTS'),
              if (!excluded && weight == 0)
                const Text(
                    'Ağırlık 0: hesaba katılmıyor. Krediyi düzenleyebilirsin.',
                    style: TextStyle(color: Colors.deepOrange)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                  isExpanded: true,
                  key: ValueKey('${t.id}:$key:${score?.letter}'),
                  initialValue: gradePoints.containsKey(score?.letter)
                      ? score!.letter
                      : '',
                  decoration: const InputDecoration(
                      labelText: 'Harf notu', border: OutlineInputBorder()),
                  items: [
                    const DropdownMenuItem(
                        value: '', child: Text('Henüz açıklanmadı')),
                    for (final g in gradeLetters)
                      DropdownMenuItem(value: g, child: Text(g))
                  ],
                  onChanged: (v) => appState.setScore(
                      c.code,
                      CourseScore(
                          midterm: score?.midterm,
                          finalExam: score?.finalExam,
                          letter: v == '' ? null : v),
                      termId: t.id)),
              Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilterChip(
                        label: const Text('Muaf / GANO dışı'),
                        selected: excluded,
                        onSelected: (v) =>
                            appState.excludeCourse(t.id, c.code, v)),
                    TextButton.icon(
                        onPressed: () =>
                            showScoreDialog(context, c, termId: t.id),
                        icon: const Icon(Icons.edit_note),
                        label: const Text('Vize / final')),
                  ]),
              if (score?.midterm != null || score?.finalExam != null)
                Text(
                    'Vize: ${score?.midterm ?? '—'} • Final: ${score?.finalExam ?? '—'}'),
            ])));
  }
}

class _TermDialog extends StatefulWidget {
  final AcademicTerm? existing;
  const _TermDialog({this.existing});
  @override
  State<_TermDialog> createState() => _TermDialogState();
}

class _TermDialogState extends State<_TermDialog> {
  late final TextEditingController _year = TextEditingController(
      text: '${widget.existing?.year ?? appState.activeTerm.year}');
  late int _season = widget.existing?.season ?? 0;
  String? _error;
  @override
  void dispose() {
    _year.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title:
              Text(widget.existing == null ? 'Dönem ekle' : 'Dönemi düzenle'),
          content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: _year,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Akademik yılın başlangıcı',
                    helperText: '2024 → 2024–2025 akademik yılı')),
            DropdownButtonFormField<int>(
                initialValue: _season,
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Güz')),
                  DropdownMenuItem(value: 1, child: Text('Bahar')),
                  DropdownMenuItem(value: 2, child: Text('Yaz'))
                ],
                onChanged: (v) => setState(() => _season = v ?? 0)),
            if (_error != null)
              Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ])),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Vazgeç')),
            FilledButton(
                onPressed: () {
                  final year = int.tryParse(_year.text.trim());
                  if (year == null || year < 1900 || year > 2200) {
                    setState(() => _error = '1900–2200 arasında bir yıl gir.');
                    return;
                  }
                  if (appState.terms.any((t) =>
                      t.id == '$year-$_season' &&
                      t.id != widget.existing?.id)) {
                    setState(() => _error = 'Bu dönem zaten ekli.');
                    return;
                  }
                  final old = widget.existing;
                  Navigator.pop(
                      context,
                      old == null
                          ? appState.addTerm(year, _season)
                          : appState.editTerm(old.id, year, _season));
                },
                child: const Text('Kaydet')),
          ]);
}

class _CoursePicker extends StatefulWidget {
  final String termId;
  const _CoursePicker({required this.termId});
  @override
  State<_CoursePicker> createState() => _CoursePickerState();
}

class _CoursePickerState extends State<_CoursePicker> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final existing = appState.term(widget.termId).courses;
    final q = fold(_query.trim());
    final list = catalog.courses
        .where((c) =>
            !existing.containsKey(courseKey(c.code)) &&
            (q.isEmpty || c.search.contains(q)))
        .toList();
    return AlertDialog(
        title: const Text('Ders ekle'),
        content: SizedBox(
            width: 480,
            height: MediaQuery.of(context).size.height * .5,
            child: Column(children: [
              TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                      labelText: 'Ders adı veya kodu',
                      prefixIcon: Icon(Icons.search))),
              const SizedBox(height: 8),
              Expanded(
                  child: list.isEmpty
                      ? const Center(
                          child: Text('Ders bulunamadı. Elle ekleyebilirsin.'))
                      : ListView.builder(
                          itemCount: list.length,
                          itemBuilder: (ctx, i) {
                            final c = list[i];
                            final program = catalog.programSummary(c);
                            final credits =
                                '${c.code} • ${fmtNum(c.credit)} kredi • ${fmtNum(c.ects)} AKTS';
                            return ListTile(
                                title: Text(c.name),
                                subtitle: Text(program.isEmpty
                                    ? credits
                                    : '$credits\n$program'),
                                onTap: () => Navigator.pop(context, c));
                          })),
            ])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Vazgeç')),
          FilledButton.tonal(
              onPressed: () async {
                final c = await showDialog<Course>(
                    context: context,
                    builder: (_) => _CourseDialog(termId: widget.termId));
                if (c != null && context.mounted) Navigator.pop(context, c);
              },
              child: const Text('Elle ders ekle'))
        ]);
  }
}

class _CourseDialog extends StatefulWidget {
  final String termId;
  final Course? course;
  const _CourseDialog({required this.termId, this.course});
  @override
  State<_CourseDialog> createState() => _CourseDialogState();
}

class _CourseDialogState extends State<_CourseDialog> {
  final _form = GlobalKey<FormState>();
  late final _code = TextEditingController(text: widget.course?.code ?? '');
  late final _name = TextEditingController(text: widget.course?.name ?? '');
  late final _credit = TextEditingController(
      text: widget.course == null ? '' : fmtNum(widget.course!.credit));
  late final _ects = TextEditingController(
      text: widget.course == null ? '' : fmtNum(widget.course!.ects));
  @override
  void dispose() {
    for (final c in [_code, _name, _credit, _ects]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _number(String? value) =>
      double.tryParse((value ?? '').trim().replaceAll(',', '.'));
  String? _validateNumber(String? value) {
    final n = _number(value);
    return n == null || !n.isFinite || n < 0
        ? '0 veya pozitif bir sayı gir.'
        : null;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title:
              Text(widget.course == null ? 'Elle ders ekle' : 'Dersi düzenle'),
          content: SingleChildScrollView(
              child: Form(
                  key: _form,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    TextFormField(
                        controller: _code,
                        textCapitalization: TextCapitalization.characters,
                        decoration:
                            const InputDecoration(labelText: 'Ders kodu'),
                        validator: (v) {
                          final key = courseKey(v ?? '');
                          if (key.isEmpty) return 'Ders kodunu gir.';
                          if (appState
                                  .term(widget.termId)
                                  .courses
                                  .containsKey(key) &&
                              key != courseKey(widget.course?.code ?? '')) {
                            return 'Bu ders bu dönemde zaten var.';
                          }
                          return null;
                        }),
                    TextFormField(
                        controller: _name,
                        decoration:
                            const InputDecoration(labelText: 'Ders adı'),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Ders adını gir.'
                            : null),
                    TextFormField(
                        controller: _credit,
                        decoration:
                            const InputDecoration(labelText: 'Yerel kredi'),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        validator: _validateNumber),
                    TextFormField(
                        controller: _ects,
                        decoration: const InputDecoration(labelText: 'AKTS'),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        validator: _validateNumber),
                    const SizedBox(height: 8),
                    const Text(
                        'Tekrar alınan ders için önceki dönemle aynı kodu kullan. 0 ağırlıklı dersler ortalamaya katılmaz.'),
                  ]))),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Vazgeç')),
            FilledButton(
                onPressed: () {
                  if (!_form.currentState!.validate()) return;
                  final old = widget.course;
                  Navigator.pop(
                      context,
                      Course(
                          code: courseKey(_code.text),
                          name: _name.text.trim(),
                          credit: _number(_credit.text)!,
                          ects: _number(_ects.text)!,
                          lang: old?.lang ?? '',
                          programs: old?.programs ?? const [],
                          search: fold('${_code.text} ${_name.text}')));
                },
                child: const Text('Kaydet')),
          ]);
}

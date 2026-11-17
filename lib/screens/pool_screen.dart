import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../models/course.dart';
import '../models/transcript.dart';
import '../state/app_state.dart';
import '../utils.dart';
import '../widgets/common.dart';
import '../widgets/course_editor.dart';

class PoolScreen extends StatefulWidget {
  const PoolScreen({super.key});

  @override
  State<PoolScreen> createState() => _PoolScreenState();
}

class _PoolScreenState extends State<PoolScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  int? _program = catalog.defaultProgram;
  bool _onlySelected = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Course> _filtered() {
    final q = fold(_query.trim());
    final courses = _onlySelected ? appState.selectedCourses : catalog.courses;
    return courses.where((c) {
      if (_program != null && !c.programs.contains(_program)) return false;
      if (q.isEmpty) return true;
      return c.search.contains(q);
    }).toList();
  }

  Future<void> _pickProgram() async {
    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.75,
        child: ListView.builder(
          itemCount: catalog.programs.length + 1,
          itemBuilder: (ctx, i) {
            if (i == 0) {
              return ListTile(
                title: const Text('Tüm programlar'),
                onTap: () => Navigator.pop(ctx, -1),
              );
            }
            final p = catalog.programs[i - 1];
            return ListTile(
              title: Text(p.name),
              subtitle: Text(p.level),
              onTap: () => Navigator.pop(ctx, i - 1),
            );
          },
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _program = result < 0 ? null : result);
  }

  Future<void> _toggle(Course c) async {
    final term = appState.activeTerm;
    final enrolled = term.courses[courseKey(c.code)];
    final messenger = ScaffoldMessenger.of(context);
    if (enrolled != null) {
      if (!_sameCatalogChoice(enrolled, c)) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(const SnackBar(
            content: Text(
          'Bu ders kodu döneme eklenmiş. Kredi veya AKTS’yi Dönemler / GANO ekranından düzenleyebilirsin.',
        )));
        return;
      }
      final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                title: const Text('Ders kaldırılsın mı?'),
                content: Text(
                    '${c.name} güncel dönemden kaldırılacak. Bu dönemdeki not, saat ve devamsızlık bilgileri de silinir.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Vazgeç')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Kaldır')),
                ],
              ));
      if (confirmed != true || !mounted) return;
      appState.removeCourse(term.id, c.code);
      return;
    }
    appState.putCourse(term.id, c);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('${c.name} eklendi'),
        action: SnackBarAction(
          label: 'Saat ekle',
          onPressed: () => showCourseEditor(context, c),
        ),
      ),
    );
  }

  bool _sameCatalogChoice(Course? selected, Course course) =>
      selected != null &&
      selected.name == course.name &&
      selected.credit == course.credit &&
      selected.ects == course.ects;

  @override
  Widget build(BuildContext context) {
    final programName =
        _program == null ? 'Tüm programlar' : catalog.programs[_program!].name;

    return Scaffold(
      appBar: AppBar(title: const Text('Ders Havuzu')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                children: [
                  TextField(
                    controller: _search,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Ders adı veya kodu ara',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _search.clear();
                                setState(() => _query = '');
                              },
                            ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SoftCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    onTap: _pickProgram,
                    child: Row(
                      children: [
                        const Icon(Icons.account_tree_outlined),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            programName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down),
                      ],
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilterChip(
                      label: const Text('Sadece seçtiklerim'),
                      selected: _onlySelected,
                      onSelected: (v) => setState(() => _onlySelected = v),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: appState,
                builder: (context, _) {
                  final list = _filtered();
                  if (list.isEmpty) {
                    return const EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'Ders bulunamadı',
                      message:
                          'Aramayı ya da program seçimini değiştirmeyi dene.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => _tile(list[i]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(Course c) {
    final scheme = Theme.of(context).colorScheme;
    final enrolled = appState.activeTerm.courses[courseKey(c.code)];
    final selected = _sameCatalogChoice(enrolled, c);
    final lang = c.lang.isEmpty ? '' : ' • ${c.lang}';
    final program = catalog.programSummary(c);

    return SoftCard(
      borderColor: selected ? scheme.primary : null,
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      onTap: () => _toggle(c),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${c.code} • ${fmtNum(c.credit)} Kredi • ${fmtNum(c.ects)} AKTS$lang',
                  style: const TextStyle(color: Colors.black54, fontSize: 12.5),
                ),
                if (program.isNotEmpty)
                  Text(program, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
          if (selected)
            IconButton(
              tooltip: 'Saat ve hoca düzenle',
              icon: const Icon(Icons.edit_calendar_outlined),
              onPressed: () => showCourseEditor(context, c),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Icon(
              selected
                  ? Icons.check_circle
                  : enrolled != null
                      ? Icons.info_outline
                      : Icons.add_circle_outline,
              color: selected ? scheme.primary : Colors.black38,
            ),
          ),
        ],
      ),
    );
  }
}

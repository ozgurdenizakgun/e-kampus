import 'package:ekampus/data/catalog.dart';
import 'package:ekampus/models/transcript.dart';
import 'package:ekampus/screens/gno_screen.dart';
import 'package:ekampus/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    catalog.courses = [transcriptCourse('MAT101', 'Matematik', 3, 5)];
    catalog.byCode = {for (final c in catalog.courses) c.code: c};
    await appState.load();
  });

  testWidgets('Telefonda dönem ekle, katalogdan ders seç ve not gir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: GnoScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dönem ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '2020');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(appState.terms.length, 2);
    final add = find.text('Bu döneme ders ekle');
    await tester.scrollUntilVisible(
      add,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(add);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Matematik'));
    await tester.pumpAndSettle();
    final grade = find.byType(DropdownButtonFormField<String>).last;
    await tester.scrollUntilVisible(
      grade,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(grade);
    await tester.pumpAndSettle();
    await tester.tap(find.text('AA').last);
    await tester.pumpAndSettle();
    expect(appState.gpa.average, 4);
    expect(appState.term('2020-0').scores['MAT101']!.letter, 'AA');
    expect(
      appState.selectedCourses,
      isEmpty,
    ); // geçmişe bakmak günceli değiştirmez
    expect(tester.takeException(), isNull);
  });

  testWidgets('Elle ders eklerken boş ve geçersiz kredi reddedilir', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: GnoScreen()));
    await tester.pumpAndSettle();
    final add = find.text('Bu döneme ders ekle');
    await tester.scrollUntilVisible(
      add,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(add);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elle ders ekle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Ders kodunu gir.'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'OZEL1');
    await tester.enterText(fields.at(1), 'Özel ders');
    await tester.enterText(fields.at(2), 'NaN');
    await tester.enterText(fields.at(3), '5');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(appState.selectedCourses, isEmpty);
    await tester.enterText(fields.at(2), '2,5');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(appState.selectedCourses.single.credit, 2.5);
    expect(appState.gpa.average, isNull);
    expect(tester.takeException(), isNull);
  });
}

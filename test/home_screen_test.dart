import 'package:ekampus/screens/gno_screen.dart';
import 'package:ekampus/screens/home_screen.dart';
import 'package:ekampus/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await appState.load();
  });

  for (final width in [320.0, 375.0, 390.0, 430.0]) {
    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets(
        'GANO card fits a $width pt iPhone with $scale text scale',
        (tester) async {
          tester.view.physicalSize = Size(width, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(platform: TargetPlatform.iOS),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scale),
                ),
                child: child!,
              ),
              home: const HomeScreen(),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final gano = find.text('Dönemler / GANO');
          await tester.scrollUntilVisible(
            gano,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Tüm derslerin ve notların'), findsOneWidget);

          final studio = find.text('YAL Studio');
          await tester.scrollUntilVisible(
            studio,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(studio, findsOneWidget);

          if (scale == 1.0) {
            await tester.tap(gano);
            await tester.pumpAndSettle();
            expect(find.byType(GnoScreen), findsOneWidget);
            expect(tester.takeException(), isNull);
          }

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        },
      );
    }
  }
}

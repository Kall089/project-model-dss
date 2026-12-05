import 'package:dss_sampah_jatinangor/main.dart';
import 'package:dss_sampah_jatinangor/state/dss_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'support/tps_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DssController ctrl;
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    ctrl = await DssController.load(storage: MemoryTpsPreferences());
  });

  testWidgets('Aplikasi DSS merender semua layar utama tanpa error layout',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(MyApp(loadController: () async => ctrl));
    await tester.pumpAndSettle();

    expect(find.textContaining('Sampah Jatinangor'), findsWidgets);
    expect(find.text('Angkut pertama'), findsOneWidget);
    expect(find.text('Ciseke'), findsWidgets);

    await tester.tap(find.text('Data'));
    await tester.pumpAndSettle();
    expect(find.text('Data TPS'), findsOneWidget);

    await tester.tap(find.text('Analisis'));
    await tester.pumpAndSettle();
    expect(find.text('Bobot'), findsOneWidget);
    expect(find.text('Matriks'), findsOneWidget);
    expect(find.text('Sensitivitas'), findsOneWidget);

    await tester.tap(find.text('Matriks'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Matriks keputusan X'), findsOneWidget);

    await tester.tap(find.text('Sensitivitas'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Titik balik urutan'), findsOneWidget);
  });

  testWidgets('Tombol Coba lagi memuat ulang tanpa Future setState error',
      (WidgetTester tester) async {
    final freshCtrl = await tester.runAsync(
      () => DssController.load(storage: MemoryTpsPreferences()),
    );
    var attempts = 0;
    await tester.pumpWidget(
      MyApp(
        loadController: () async {
          attempts++;
          if (attempts == 1) {
            throw StateError('simulasi gagal pertama');
          }
          return freshCtrl!;
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Data TPS belum bisa dibuka.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Angkut pertama'), findsOneWidget);
  });
}

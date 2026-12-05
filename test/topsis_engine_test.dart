import 'package:dss_sampah_jatinangor/data/scenarios.dart';
import 'package:dss_sampah_jatinangor/engine/ahp_engine.dart';
import 'package:dss_sampah_jatinangor/engine/topsis_engine.dart';
import 'package:dss_sampah_jatinangor/models/tps_alternative.dart';
import 'package:dss_sampah_jatinangor/state/dss_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/tps_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final defaultWeights = AhpEngine.calculate(
    AhpEngine.buildMatrixFromPairs(Scenarios.defaultAhpPairs),
  ).weights;

  group('TopsisEngine & Matriks Keputusan Jurnal Verification', () {
    test('Dataset default jurnal menempatkan Ciseke #1, Hegarmanah #2, Sayang #3',
        () async {
      final ctrl = await DssController.load(
        storage: MemoryTpsPreferences(),
      );

      final res = ctrl.topsisResult;
      for (final s in res.preferenceScores) {
        expect(s, inInclusiveRange(0.0, 1.0));
      }

      expect(res.rankedAlternative[0].alternative.id, equals('A1'));
      expect(res.rankedAlternative[0].preferenceScore, closeTo(0.7269, 1e-3));
      expect(res.rankedAlternative[1].alternative.id, equals('A2'));
      expect(res.rankedAlternative[1].preferenceScore, closeTo(0.6661, 1e-3));
      expect(res.rankedAlternative[2].alternative.id, equals('A3'));
      expect(res.rankedAlternative[2].preferenceScore, closeTo(0.3006, 1e-3));
    });

    test('Pembaruan data awal shift secara langsung menggeser #1 ke TPS Sayang',
        () async {
      final ctrl = await DssController.load(
        storage: MemoryTpsPreferences(),
      );
      final a1 = ctrl.baseAlternativeById('A1')!;
      final a2 = ctrl.baseAlternativeById('A2')!;

      await ctrl.upsertAlternative(a1.copyWith(c1Volume: 20, c2Density: 2));
      await ctrl.upsertAlternative(a2.copyWith(c1Volume: 15, c2Density: 2));

      expect(
        ctrl.topsisResult.rankedAlternative.first.alternative.id,
        equals('A3'),
      );
    });

    test('Edge case nilai nol dan nilai identik tidak menghasilkan NaN', () {
      const identical = [
        TpsAlternative(
          id: 'A1',
          name: 'TPS 1',
          description: '',
          isCampusArea: true,
          c1Volume: 0,
          c2Density: 0,
          c3Distance: 0,
          c4Congestion: 0,
        ),
        TpsAlternative(
          id: 'A2',
          name: 'TPS 2',
          description: '',
          isCampusArea: true,
          c1Volume: 0,
          c2Density: 0,
          c3Distance: 0,
          c4Congestion: 0,
        ),
      ];

      final res = TopsisEngine.calculate(
        alternatives: identical,
        weights: defaultWeights,
      );

      for (final s in res.preferenceScores) {
        expect(s.isNaN, isFalse);
        expect(s, equals(0.0));
      }
    });
  });
}

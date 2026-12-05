import 'package:dss_sampah_jatinangor/data/scenarios.dart';
import 'package:dss_sampah_jatinangor/engine/ahp_engine.dart';
import 'package:dss_sampah_jatinangor/state/dss_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/tps_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('AhpEngine Verification', () {
    test('Preset matriks jurnal menghasilkan bobot akurat & CR <= 0.10', () {
      final matrix = AhpEngine.buildMatrixFromPairs(Scenarios.defaultAhpPairs);
      final res = AhpEngine.calculate(matrix);

      final sumW = res.weights.fold<double>(0.0, (a, b) => a + b);
      expect(sumW, closeTo(1.0, 1e-4));

      expect(res.weights[0], closeTo(0.4658, 1e-3));
      expect(res.weights[1], closeTo(0.2771, 1e-3));
      expect(res.weights[2], closeTo(0.0960, 1e-3));
      expect(res.weights[3], closeTo(0.1611, 1e-3));

      expect(res.lambdaMax, closeTo(4.0310, 1e-3));
      expect(res.ci, closeTo(0.0103, 1e-3));
      expect(res.ri, equals(0.90));
      expect(res.cr, closeTo(0.0115, 1e-3));
      expect(res.isValid, isTrue);
    });

    test('Matriks bertentangan menghasilkan CR > 0.10 & saran perbaikan valid', () async {
      final ctrl = await DssController.load(storage: MemoryTpsPreferences());
      ctrl.updateAhpPair(5, 5.0);

      expect(ctrl.ahpResult.cr, closeTo(0.2073, 1e-3));
      expect(ctrl.ahpResult.isValid, isFalse);

      expect(ctrl.activeValidWeights[0], closeTo(0.4658, 1e-3));

      final suggestion = ctrl.ahpSuggestion;
      expect(suggestion, isNotNull);
      ctrl.applyAhpSuggestion();
      expect(ctrl.ahpResult.isValid, isTrue);
    });
  });
}

import 'dart:convert';

import 'package:dss_sampah_jatinangor/data/mysql_api_service.dart';
import 'package:dss_sampah_jatinangor/data/scenarios.dart';
import 'package:dss_sampah_jatinangor/models/tps_alternative.dart';
import 'package:dss_sampah_jatinangor/state/dss_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'support/tps_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Pasar Sehat Map Fallback & MySQL API Integration', () {
    test('TPS Pasar Sehat tanpa koordinat eksplisit tetap memiliki titik peta valid',
        () {
      const pasarSehat = TpsAlternative(
        id: 'A5',
        name: 'TPS Pasar Sehat',
        description: 'Pasar Sehat Jatinangor',
        isCampusArea: false,
        c1Volume: 60,
        c2Density: 4,
        c3Distance: 10.2,
        c4Congestion: 3,
      );

      expect(pasarSehat.hasCoordinates, isFalse);
      final pt = Scenarios.resolveCoordinates(pasarSehat);
      expect(pt, isNotNull);
      expect(Scenarios.isInsideJatinangor(pt!), isTrue);
    });

    test('Toggle cakupan beralih antara 3 klaster jurnal dan semua 10 TPS',
        () async {
      final ctrl = await DssController.load(storage: MemoryTpsPreferences());
      expect(ctrl.alternatives.length, equals(3));

      await ctrl.toggleExtendedDataset(true);
      expect(ctrl.alternatives.length, equals(10));
      expect(
        ctrl.alternatives.any((t) => t.name.contains('Pasar Sehat')),
        isTrue,
      );

      await ctrl.toggleExtendedDataset(false);
      expect(ctrl.alternatives.length, equals(3));
    });

    test('DssController memuat bootstrap MySQL dan berpindah shift dengan mulus',
        () async {
      final mockClient = MockClient((req) async {
        if (req.url.path == '/api/bootstrap') {
          final isShift1 = req.url.queryParameters['shiftId'] == '1';
          return http.Response(
            jsonEncode({
              'ok': true,
              'database': 'dss_sampah_jatinangor',
              'activeShift': {
                'id': isShift1 ? 1 : 2,
                'tanggal': '2026-12-05',
                'shift': isShift1 ? 'pagi' : 'siang',
                'petugas': 'Hendra',
                'catatan': 'Uji shift',
              },
              'shifts': [
                {
                  'id': 2,
                  'tanggal': '2026-12-05',
                  'shift': 'siang',
                  'petugas': 'Hendra',
                  'catatan': 'Shift siang',
                },
                {
                  'id': 1,
                  'tanggal': '2026-12-05',
                  'shift': 'pagi',
                  'petugas': 'Cecep',
                  'catatan': 'Shift pagi',
                },
              ],
              'tps': [
                {
                  'id': 'A1',
                  'nama': 'TPS Area Ciseke',
                  'kawasan': 'Ciseke',
                  'zona': 'kampus',
                  'latitude': -6.9346,
                  'longitude': 107.7765,
                  'klaster_jurnal': 1,
                  'volume_persen': isShift1 ? 25 : 95,
                  'kepadatan': isShift1 ? 2 : 5,
                  'jarak_km': 6.5,
                  'aksesibilitas': 5,
                },
                {
                  'id': 'A2',
                  'nama': 'TPS Area Hegarmanah',
                  'kawasan': 'Hegarmanah',
                  'zona': 'kampus',
                  'latitude': -6.9387,
                  'longitude': 107.7786,
                  'klaster_jurnal': 1,
                  'volume_persen': isShift1 ? 20 : 90,
                  'kepadatan': isShift1 ? 2 : 5,
                  'jarak_km': 8.0,
                  'aksesibilitas': 5,
                },
                {
                  'id': 'A3',
                  'nama': 'TPS Area Sayang',
                  'kawasan': 'Sayang',
                  'zona': 'warga',
                  'latitude': -6.9472,
                  'longitude': 107.7718,
                  'klaster_jurnal': 1,
                  'volume_persen': isShift1 ? 88 : 65,
                  'kepadatan': 3,
                  'jarak_km': 4.5,
                  'aksesibilitas': 3,
                },
              ],
              'ahpPairs': [2.0, 4.0, 3.0, 3.0, 2.0, 0.5],
              'counts': {'tps': 10, 'shift_penugasan': 6, 'observasi_tps': 60},
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'ok': true}), 200);
      });

      final api = MysqlApiService(client: mockClient);
      final ctrl = await DssController.load(
        storage: MemoryTpsPreferences(),
        api: api,
      );

      expect(ctrl.isMysqlConnected, isTrue);
      expect(ctrl.shifts.length, equals(2));
      expect(ctrl.topsisResult.rankedAlternative.first.alternative.id, 'A1');

      await ctrl.selectShift(1);
      expect(ctrl.activeShift?.id, equals(1));
      expect(ctrl.topsisResult.rankedAlternative.first.alternative.id, 'A3');
    });
  });
}

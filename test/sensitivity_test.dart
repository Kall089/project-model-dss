import 'package:dss_sampah_jatinangor/data/tps_csv.dart';
import 'package:dss_sampah_jatinangor/models/tps_alternative.dart';
import 'package:dss_sampah_jatinangor/state/dss_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/tps_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('Sensitivity Analysis & Clean 5-Column CSV Validation', () {
    test('Bobot C3 Jarak ekstrem (0.80) menaikkan TPS Sayang ke Peringkat #1',
        () async {
      final ctrl = await DssController.load(
        storage: MemoryTpsPreferences(),
      );

      ctrl.applySensitivityFocus(2, focusWeight: 0.80);

      final sumSim =
          ctrl.sensitivityWeights.fold<double>(0.0, (a, b) => a + b);
      expect(sumSim, closeTo(1.0, 1e-6));

      final winner = ctrl.sensitivityTopsisResult.rankedAlternative.first;
      expect(winner.alternative.id, equals('A3'));
    });

    test('CSV murni 5 kolom (TPS, Volume, Kepadatan, Jarak, Akses) berhasil dibaca',
        () {
      const fiveColCsv = 'TPS,Volume,Kepadatan,Jarak,Akses\n'
          'TPS Area Ciseke,60,4,6.5,3\n'
          'TPS Caringin,48,3,5.8,2';

      final parsed = TpsCsv.decode(fiveColCsv);
      expect(parsed.length, equals(2));
      expect(parsed[0].name, equals('TPS Area Ciseke'));
      expect(parsed[0].isCampusArea, isTrue);
      expect(parsed[0].hasCoordinates, isTrue);
      expect(parsed[1].name, equals('TPS Caringin'));
      expect(parsed[1].isCampusArea, isFalse);
    });

    test('CSV yang masih memiliki kolom kondisi ditolak secara eksplisit', () {
      const legacyCsv =
          'kode,nama,kondisi,isi_bak,kepadatan,jarak_km,kemacetan\n'
          'A1,TPS Ciseke,aktif,80,4,6.5,3';

      expect(
        () => TpsCsv.decode(legacyCsv),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message.toLowerCase(),
            'pesan tolak kolom kondisi',
            contains('kondisi'),
          ),
        ),
      );
    });

    test('Validasi CSV menolak berkas jika nilai kriteria tidak valid', () {
      const invalidCsv = 'TPS,Volume,Kepadatan,Jarak,Aksesibilitas\n'
          'TPS Area Ciseke,55,3,9.5,3\n'
          'TPS Area Sayang,60,3.5,7.0,3';

      expect(
        () => TpsCsv.decode(invalidCsv),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'baris dan kolom',
            contains('Baris 3: Kepadatan'),
          ),
        ),
      );
    });

    test('Encode dan decode penyimpanan mempertahankan TPS tanpa koordinat (null)',
        () {
      const noCoords = [
        TpsAlternative(
          id: 'A5',
          name: 'TPS Pasar Sehat',
          description: 'Pasar Sehat Jatinangor',
          isCampusArea: false,
          c1Volume: 60,
          c2Density: 4,
          c3Distance: 10.2,
          c4Congestion: 3,
        ),
      ];
      final encoded = TpsCsv.encodeStorage(noCoords);
      final decoded = TpsCsv.decode(encoded);
      expect(decoded.single.latitude, isNull);
      expect(decoded.single.longitude, isNull);
    });
  });
}

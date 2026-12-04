import 'dart:math' as math;
import '../models/tps_alternative.dart';

enum ScenarioPreset {
  normal('Normal (Harian Standar)'),
  mahasiswaAktif('Mahasiswa Aktif/Ujian'),
  liburSemester('Libur Semester');

  final String label;
  const ScenarioPreset(this.label);
}

class Scenarios {
  Scenarios._();

  static const List<double> defaultAhpPairs = [
    2.0,
    4.0,
    3.0,
    3.0,
    2.0,
    0.5,
  ];

  static const List<MapEntry<String, double>> saatyScaleOptions = [
    MapEntry('1/9', 1.0 / 9.0),
    MapEntry('1/8', 1.0 / 8.0),
    MapEntry('1/7', 1.0 / 7.0),
    MapEntry('1/6', 1.0 / 6.0),
    MapEntry('1/5', 1.0 / 5.0),
    MapEntry('1/4', 1.0 / 4.0),
    MapEntry('1/3', 1.0 / 3.0),
    MapEntry('1/2', 1.0 / 2.0),
    MapEntry('1', 1.0),
    MapEntry('2', 2.0),
    MapEntry('3', 3.0),
    MapEntry('4', 4.0),
    MapEntry('5', 5.0),
    MapEntry('6', 6.0),
    MapEntry('7', 7.0),
    MapEntry('8', 8.0),
    MapEntry('9', 9.0),
  ];

  static List<TpsAlternative> getAlternatives(
    ScenarioPreset preset, {
    bool includeExtended = false,
  }) {
    late final List<TpsAlternative> coreThree;
    late final List<TpsAlternative> extraTwo;

    switch (preset) {
      case ScenarioPreset.normal:
        coreThree = const [
          TpsAlternative(
            id: 'A1',
            name: 'TPS Area Ciseke',
            description: 'Pusat indekos & kuliner padat mahasiswa',
            isCampusArea: true,
            c1Volume: 60,
            c2Density: 4,
            c3Distance: 6.5,
            c4Congestion: 3,
          ),
          TpsAlternative(
            id: 'A2',
            name: 'TPS Area Hegarmanah',
            description: 'Hunian mahasiswa & warga dengan akses jalan sempit',
            isCampusArea: true,
            c1Volume: 55,
            c2Density: 4,
            c3Distance: 8.0,
            c4Congestion: 4,
          ),
          TpsAlternative(
            id: 'A3',
            name: 'TPS Area Sayang',
            description: 'Permukaan campuran dekat jalur utama',
            isCampusArea: true,
            c1Volume: 42,
            c2Density: 3,
            c3Distance: 4.5,
            c4Congestion: 2,
          ),
        ];
        extraTwo = const [
          TpsAlternative(
            id: 'A4',
            name: 'TPS Area Cikeruh',
            description: 'Area penyangga & permukiman penduduk lokal',
            isCampusArea: false,
            c1Volume: 42,
            c2Density: 3,
            c3Distance: 9.5,
            c4Congestion: 2,
          ),
          TpsAlternative(
            id: 'A5',
            name: 'TPS Pasar Sehat',
            description: 'Pusat aktivitas niaga & pasar tradisional Jatinangor',
            isCampusArea: false,
            c1Volume: 68,
            c2Density: 4,
            c3Distance: 10.2,
            c4Congestion: 3,
          ),
        ];
        break;
      case ScenarioPreset.mahasiswaAktif:
        coreThree = const [
          TpsAlternative(
            id: 'A1',
            name: 'TPS Area Ciseke',
            description: 'Pusat indekos & kuliner padat mahasiswa',
            isCampusArea: true,
            c1Volume: 95,
            c2Density: 5,
            c3Distance: 6.5,
            c4Congestion: 5,
          ),
          TpsAlternative(
            id: 'A2',
            name: 'TPS Area Hegarmanah',
            description: 'Hunian mahasiswa & warga dengan akses jalan sempit',
            isCampusArea: true,
            c1Volume: 90,
            c2Density: 5,
            c3Distance: 8.0,
            c4Congestion: 5,
          ),
          TpsAlternative(
            id: 'A3',
            name: 'TPS Area Sayang',
            description: 'Permukaan campuran dekat jalur utama',
            isCampusArea: true,
            c1Volume: 65,
            c2Density: 3,
            c3Distance: 4.5,
            c4Congestion: 3,
          ),
        ];
        extraTwo = const [
          TpsAlternative(
            id: 'A4',
            name: 'TPS Area Cikeruh',
            description: 'Area penyangga & permukiman penduduk lokal',
            isCampusArea: false,
            c1Volume: 55,
            c2Density: 3,
            c3Distance: 9.5,
            c4Congestion: 3,
          ),
          TpsAlternative(
            id: 'A5',
            name: 'TPS Pasar Sehat',
            description: 'Pusat aktivitas niaga & pasar tradisional Jatinangor',
            isCampusArea: false,
            c1Volume: 72,
            c2Density: 4,
            c3Distance: 10.2,
            c4Congestion: 4,
          ),
        ];
        break;
      case ScenarioPreset.liburSemester:
        coreThree = const [
          TpsAlternative(
            id: 'A1',
            name: 'TPS Area Ciseke',
            description: 'Pusat indekos & kuliner padat mahasiswa',
            isCampusArea: true,
            c1Volume: 20,
            c2Density: 2,
            c3Distance: 6.5,
            c4Congestion: 2,
          ),
          TpsAlternative(
            id: 'A2',
            name: 'TPS Area Hegarmanah',
            description: 'Hunian mahasiswa & warga dengan akses jalan sempit',
            isCampusArea: true,
            c1Volume: 15,
            c2Density: 2,
            c3Distance: 8.0,
            c4Congestion: 2,
          ),
          TpsAlternative(
            id: 'A3',
            name: 'TPS Area Sayang',
            description: 'Permukaan campuran dekat jalur utama',
            isCampusArea: true,
            c1Volume: 60,
            c2Density: 4,
            c3Distance: 4.5,
            c4Congestion: 2,
          ),
        ];
        extraTwo = const [
          TpsAlternative(
            id: 'A4',
            name: 'TPS Area Cikeruh',
            description: 'Area penyangga & permukiman penduduk lokal',
            isCampusArea: false,
            c1Volume: 50,
            c2Density: 3,
            c3Distance: 9.5,
            c4Congestion: 2,
          ),
          TpsAlternative(
            id: 'A5',
            name: 'TPS Pasar Sehat',
            description: 'Pusat aktivitas niaga & pasar tradisional Jatinangor',
            isCampusArea: false,
            c1Volume: 78,
            c2Density: 4,
            c3Distance: 10.2,
            c4Congestion: 3,
          ),
        ];
        break;
    }
    return includeExtended ? [...coreThree, ...extraTwo] : coreThree;
  }

  static List<TpsAlternative> randomize(
    List<TpsAlternative> current, {
    int? seed,
  }) {
    final rng = math.Random(seed);
    return current.map((tps) {
      final randomVolume = (15 + rng.nextInt(86).toDouble());
      final randomDensity = (1 + rng.nextInt(5)).toDouble();
      final randomDistance =
          double.parse((2.0 + rng.nextDouble() * 12.0).toStringAsFixed(1));
      final randomCongestion = (1 + rng.nextInt(5)).toDouble();

      return tps.copyWith(
        c1Volume: randomVolume,
        c2Density: randomDensity,
        c3Distance: randomDistance,
        c4Congestion: randomCongestion,
      );
    }).toList();
  }
}

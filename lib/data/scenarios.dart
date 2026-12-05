import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import '../models/tps_alternative.dart';

class Scenarios {
  Scenarios._();

  static const LatLng jatinangorCenter = LatLng(-6.9390, 107.7758);
  static const LatLng tpaExitPoint = LatLng(-6.9212, 107.7915);

  static const double boundsSouth = -6.980;
  static const double boundsNorth = -6.880;
  static const double boundsWest = 107.730;
  static const double boundsEast = 107.830;
  static const LatLng boundsSouthWest = LatLng(boundsSouth, boundsWest);
  static const LatLng boundsNorthEast = LatLng(boundsNorth, boundsEast);
  static const double mapMinZoom = 14.0;
  static const double mapMaxZoom = 18.5;

  static bool isInsideJatinangor(LatLng p) =>
      p.latitude >= boundsSouth &&
      p.latitude <= boundsNorth &&
      p.longitude >= boundsWest &&
      p.longitude <= boundsEast;

  static bool inferCampusZone({
    required String name,
    required String description,
    required double density,
  }) {
    final text = '$name $description'.toLowerCase();
    const wargaKeywords = [
      'sayang',
      'cikeruh',
      'pasar',
      'caringin',
      'jatiroke',
      'cileles',
      'cilayung',
      'cipacing',
      'mekargalih',
    ];
    for (final kw in wargaKeywords) {
      if (text.contains(kw) && !text.contains('ciseke')) {
        return false;
      }
    }
    const kampusKeywords = [
      'ciseke',
      'hegarmanah',
      'cibeusi',
      'gkpn',
      'jgk',
      'gerbang',
      'unpad',
      'itb',
      'ipdn',
      'ikopin',
      'kos',
    ];
    for (final kw in kampusKeywords) {
      if (text.contains(kw)) return true;
    }
    return density >= 4;
  }

  /// Titik perkiraan klaster TPS yang dikenal di Jatinangor. Dipakai sebagai
  /// cadangan bila data TPS (CSV lama / input manual) belum punya koordinat,
  /// supaya penanda tetap tampil di peta.
  static (double, double)? knownCoordinatesForName(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('ciseke')) return (-6.9346, 107.7765);
    if (lower.contains('hegarmanah')) return (-6.9387, 107.7786);
    if (lower.contains('sayang')) return (-6.9472, 107.7718);
    if (lower.contains('pasar')) return (-6.9318, 107.7728);
    if (lower.contains('cikeruh')) return (-6.9382, 107.7720);
    if (lower.contains('cibeusi')) return (-6.9410, 107.7680);
    if (lower.contains('caringin')) return (-6.9262, 107.7695);
    if (lower.contains('jatiroke')) return (-6.9335, 107.7615);
    if (lower.contains('cileles')) return (-6.9478, 107.7585);
    if (lower.contains('mekargalih')) return (-6.9455, 107.7868);
    if (lower.contains('cintamulya')) return (-6.9318, 107.7555);
    return null;
  }

  static const List<double> defaultAhpPairs = [
    2.0,
    4.0,
    3.0,
    3.0,
    2.0,
    0.5,
  ];

  static const List<(int, int)> defaultPairIndices = [
    (0, 1),
    (0, 2),
    (0, 3),
    (1, 2),
    (1, 3),
    (2, 3),
  ];

  static const List<String> shortCriteriaNames = [
    'Volume',
    'Kepadatan',
    'Jarak',
    'Aksesibilitas',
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

  static String formatSaatyValue(double val) {
    for (final entry in saatyScaleOptions) {
      if ((entry.value - val).abs() < 0.015) return entry.key;
    }
    return val.toStringAsFixed(2);
  }

  static String describeSaatyComparison(
    String leftName,
    String rightName,
    double val,
  ) {
    if ((val - 1.0).abs() < 0.01) {
      return '$leftName dan $rightName sama penting';
    }

    final winner = val > 1.0 ? leftName : rightName;
    final strength = val > 1.0 ? val : (1.0 / val);

    if (strength <= 3.2) return '$winner sedikit lebih penting';
    if (strength <= 5.5) return '$winner lebih penting';
    if (strength <= 7.5) return '$winner jauh lebih penting';
    return '$winner mutlak lebih penting';
  }

  /// Tiga klaster alternatif resmi pada Bab IV.A jurnal.
  static const journalIds = <String>{'A1', 'A2', 'A3'};

  static bool isJournalCluster(String id) => journalIds.contains(id);

  static LatLng? resolveCoordinates(TpsAlternative tps) {
    if (tps.hasCoordinates) return LatLng(tps.latitude!, tps.longitude!);
    final known = knownCoordinatesForName(tps.name);
    return known == null ? null : LatLng(known.$1, known.$2);
  }

  static List<TpsAlternative> randomize(
    List<TpsAlternative> current, {
    int? seed,
  }) {
    final rng = math.Random(seed);
    return current.map((tps) {
      final randomVolume = (20 + rng.nextInt(76)).toDouble();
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

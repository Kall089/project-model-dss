enum FillStatus {
  kritis,
  tinggi,
  normal,
}

class TpsAlternative {
  final String id;
  final String name;
  final String description;
  final bool isCampusArea;
  final double c1Volume;
  final double c2Density;
  final double c3Distance;
  final double c4Congestion;
  final double? latitude;
  final double? longitude;

  const TpsAlternative({
    required this.id,
    required this.name,
    required this.description,
    required this.isCampusArea,
    required this.c1Volume,
    required this.c2Density,
    required this.c3Distance,
    required this.c4Congestion,
    this.latitude,
    this.longitude,
  });

  List<double> get values => [c1Volume, c2Density, c3Distance, c4Congestion];
  bool get hasCoordinates => latitude != null && longitude != null;

  String get shortName => name.replaceFirst(RegExp(r'^TPS (Area )?'), '');

  FillStatus get fillStatus {
    if (c1Volume >= 80) return FillStatus.kritis;
    if (c1Volume >= 60) return FillStatus.tinggi;
    return FillStatus.normal;
  }

  String get fillStatusLabel {
    switch (fillStatus) {
      case FillStatus.kritis:
        return 'Kritis';
      case FillStatus.tinggi:
        return 'Tinggi';
      case FillStatus.normal:
        return 'Normal';
    }
  }

  TpsAlternative copyWith({
    String? id,
    String? name,
    String? description,
    bool? isCampusArea,
    double? c1Volume,
    double? c2Density,
    double? c3Distance,
    double? c4Congestion,
    double? latitude,
    double? longitude,
    bool clearCoordinates = false,
  }) {
    return TpsAlternative(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      isCampusArea: isCampusArea ?? this.isCampusArea,
      c1Volume: c1Volume ?? this.c1Volume,
      c2Density: c2Density ?? this.c2Density,
      c3Distance: c3Distance ?? this.c3Distance,
      c4Congestion: c4Congestion ?? this.c4Congestion,
      latitude: clearCoordinates ? null : (latitude ?? this.latitude),
      longitude: clearCoordinates ? null : (longitude ?? this.longitude),
    );
  }
}

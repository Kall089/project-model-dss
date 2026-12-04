class TpsAlternative {
  final String id;
  final String name;
  final String description;
  final bool isCampusArea;
  final double c1Volume;
  final double c2Density;
  final double c3Distance;
  final double c4Congestion;

  const TpsAlternative({
    required this.id,
    required this.name,
    required this.description,
    required this.isCampusArea,
    required this.c1Volume,
    required this.c2Density,
    required this.c3Distance,
    required this.c4Congestion,
  });

  List<double> get values => [c1Volume, c2Density, c3Distance, c4Congestion];

  factory TpsAlternative.fromJson(Map<String, dynamic> json) {
    return TpsAlternative(
      id: json['id'] as String,
      name: json['name'] as String,
      description: (json['description'] as String?) ?? '',
      isCampusArea: (json['is_campus_area'] as bool? ?? true),
      c1Volume: (json['c1_volume'] as num).toDouble(),
      c2Density: (json['c2_density'] as num).toDouble(),
      c3Distance: (json['c3_distance'] as num).toDouble(),
      c4Congestion: (json['c4_congestion'] as num).toDouble(),
    );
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
    );
  }
}

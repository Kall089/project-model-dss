enum CriteriaType { benefit, cost }

class CriteriaModel {
  final String code;
  final String name;
  final String unit;
  final CriteriaType type;
  final double minValue;
  final double maxValue;
  final bool isInteger;

  const CriteriaModel({
    required this.code,
    required this.name,
    required this.unit,
    required this.type,
    required this.minValue,
    required this.maxValue,
    this.isInteger = false,
  });

  bool get isBenefit => type == CriteriaType.benefit;

  static const List<CriteriaModel> defaultCriteria = [
    CriteriaModel(
      code: 'C1',
      name: 'Volume Aktual Sampah',
      unit: '%',
      type: CriteriaType.benefit,
      minValue: 0,
      maxValue: 100,
    ),
    CriteriaModel(
      code: 'C2',
      name: 'Kepadatan Penduduk Sekitar TPS',
      unit: 'Skala 1 - 5',
      type: CriteriaType.benefit,
      minValue: 1,
      maxValue: 5,
      isInteger: true,
    ),
    CriteriaModel(
      code: 'C3',
      name: 'Jarak Tempuh ke TPA',
      unit: 'km',
      type: CriteriaType.cost,
      minValue: 0.5,
      maxValue: 50.0,
    ),
    CriteriaModel(
      code: 'C4',
      name: 'Tingkat Aksesibilitas Jalan',
      unit: 'Skala 1 - 5',
      type: CriteriaType.cost,
      minValue: 1,
      maxValue: 5,
      isInteger: true,
    ),
  ];
}

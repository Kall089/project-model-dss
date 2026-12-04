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
      code: "C1",
      name: "Volume Aktual Sampah",
      unit: "%",
      type: CriteriaType.benefit,
      minValue: 0,
      maxValue: 100,
    ),
    CriteriaModel(
      code: "C2",
      name: "Kepadatan Penduduk Sekitar",
      unit: "Skala 1 - 5",
      type: CriteriaType.benefit,
      minValue: 1,
      maxValue: 5,
      isInteger: true,
    ),
    CriteriaModel(
      code: "C3",
      name: "Jarak tempuh ke TPA",
      unit: "km",
      type: CriteriaType.cost,
      minValue: 1.0,
      maxValue: 15.0,
    ),
    CriteriaModel(
      code: "C4",
      name: "Aksesibilitas / Kemacetan Jalan",
      unit: "Skala 1 - 5",
      type: CriteriaType.cost,
      minValue: 1,
      maxValue: 5,
      isInteger: true,
    ),
  ];
}

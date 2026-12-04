import 'tps_alternative.dart';

class RankedAlternative {
  final TpsAlternative alternative;
  final int originIndex;
  final double distancePositive;
  final double distanceNegative;
  final double preferenceScore;
  final int rank;

  const RankedAlternative({
    required this.alternative,
    required this.originIndex,
    required this.distancePositive,
    required this.distanceNegative,
    required this.preferenceScore,
    required this.rank,
  });
}

class TopsisResult {
  final List<TpsAlternative> alternatives;
  final List<double> weightUsed;
  final List<List<double>> decisionMatrix;
  final List<List<double>> normalizedMatrix;
  final List<List<double>> weightedMatrix;
  final List<double> idealPositive;
  final List<double> idealNegative;
  final List<double> distancePositive;
  final List<double> distanceNegative;
  final List<double> preferenceScores;
  final List<RankedAlternative> rankedAlternative;

  const TopsisResult({
    required this.alternatives,
    required this.weightUsed,
    required this.decisionMatrix,
    required this.normalizedMatrix,
    required this.weightedMatrix,
    required this.idealPositive,
    required this.idealNegative,
    required this.distancePositive,
    required this.distanceNegative,
    required this.preferenceScores,
    required this.rankedAlternative,
  });
}

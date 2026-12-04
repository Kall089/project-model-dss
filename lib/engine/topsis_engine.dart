import 'dart:math' as math;

import '../models/criteria_model.dart';
import '../models/topsis_result.dart';
import '../models/tps_alternative.dart';

class TopsisEngine {
  TopsisEngine._();

  static TopsisResult calculate({
    required List<TpsAlternative> alternatives,
    required List<double> weights,
    List<CriteriaModel> criteria = CriteriaModel.defaultCriteria,
  }) {
    final int m = alternatives.length;
    final int n = criteria.length;

    if (m == 0) {
      return TopsisResult(
        alternatives: const [],
        weightUsed: weights,
        decisionMatrix: const [],
        normalizedMatrix: const [],
        weightedMatrix: const [],
        idealPositive: List<double>.filled(n, 0.0),
        idealNegative: List<double>.filled(n, 0.0),
        distancePositive: const [],
        distanceNegative: const [],
        preferenceScores: const [],
        rankedAlternative: const [],
      );
    }

    final decisionMatrix = alternatives.map((tps) => tps.values).toList();
    final normalizedMatrix = List.generate(
      m,
      (_) => List<double>.filled(n, 0.0),
    );

    for (int j = 0; j < n; j++) {
      double sumSquares = 0.0;
      for (int i = 0; i < m; i++) {
        final val = decisionMatrix[i][j];
        sumSquares += val * val;
      }
      final denom = math.sqrt(sumSquares);

      for (int i = 0; i < m; i++) {
        normalizedMatrix[i][j] =
            denom == 0.0 ? 0.0 : decisionMatrix[i][j] / denom;
      }
    }

    final weightedMatrix = List.generate(
      m,
      (i) => List.generate(n, (j) => normalizedMatrix[i][j] * weights[j]),
    );

    final idealPositive = List<double>.filled(n, 0.0);
    final idealNegative = List<double>.filled(n, 0.0);

    for (int j = 0; j < n; j++) {
      final colValues = [for (int i = 0; i < m; i++) weightedMatrix[i][j]];
      final maxVal = colValues.reduce(math.max);
      final minVal = colValues.reduce(math.min);

      if (criteria[j].isBenefit) {
        idealPositive[j] = maxVal;
        idealNegative[j] = minVal;
      } else {
        idealPositive[j] = minVal;
        idealNegative[j] = maxVal;
      }
    }

    final distancePositive = List<double>.filled(m, 0.0);
    final distanceNegative = List<double>.filled(m, 0.0);
    final preferenceScores = List<double>.filled(m, 0.0);

    for (int i = 0; i < m; i++) {
      double sumPos = 0.0;
      double sumNeg = 0.0;

      for (int j = 0; j < n; j++) {
        final diffPos = weightedMatrix[i][j] - idealPositive[j];
        final diffNeg = weightedMatrix[i][j] - idealNegative[j];
        sumPos += diffPos * diffPos;
        sumNeg += diffNeg * diffNeg;
      }

      final dPos = math.sqrt(sumPos);
      final dNeg = math.sqrt(sumNeg);

      distancePositive[i] = dPos;
      distanceNegative[i] = dNeg;
      final totalDist = dPos + dNeg;
      preferenceScores[i] = totalDist == 0.0 ? 0.0 : dNeg / totalDist;
    }

    final tempList = List.generate(
      m,
      (i) => RankedAlternative(
        alternative: alternatives[i],
        originIndex: i,
        distancePositive: distancePositive[i],
        distanceNegative: distanceNegative[i],
        preferenceScore: preferenceScores[i],
        rank: 0,
      ),
    );

    tempList.sort((a, b) {
      final cmp = b.preferenceScore.compareTo(a.preferenceScore);
      return cmp != 0 ? cmp : a.originIndex.compareTo(b.originIndex);
    });

    final rankedList = List.generate(
      m,
      (idx) => RankedAlternative(
        alternative: tempList[idx].alternative,
        originIndex: tempList[idx].originIndex,
        distancePositive: tempList[idx].distancePositive,
        distanceNegative: tempList[idx].distanceNegative,
        preferenceScore: tempList[idx].preferenceScore,
        rank: idx + 1,
      ),
    );

    return TopsisResult(
      alternatives: alternatives,
      weightUsed: List<double>.unmodifiable(weights),
      decisionMatrix: decisionMatrix,
      normalizedMatrix: normalizedMatrix,
      weightedMatrix: weightedMatrix,
      idealPositive: idealPositive,
      idealNegative: idealNegative,
      distancePositive: distancePositive,
      distanceNegative: distanceNegative,
      preferenceScores: preferenceScores,
      rankedAlternative: rankedList,
    );
  }
}

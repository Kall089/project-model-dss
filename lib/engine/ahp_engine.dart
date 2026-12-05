import '../models/ahp_result.dart';

class AhpEngine {
  AhpEngine._();

  static const Map<int, double> _randomIndexTable = {
    1: 0.00,
    2: 0.00,
    3: 0.58,
    4: 0.90,
    5: 1.12,
    6: 1.24,
  };

  static List<List<double>> buildMatrixFromPairs(List<double> pairs) {
    assert(pairs.length == 6, 'Harus terdapat 6 pasangan perbandingan');
    final matrix = List.generate(4, (_) => List<double>.filled(4, 1.0));
    int idx = 0;

    for (int i = 0; i < 4; i++) {
      for (int j = i + 1; j < 4; j++) {
        final val = pairs[idx++];
        matrix[i][j] = val;
        matrix[j][i] = 1.0 / val;
      }
    }
    return matrix;
  }

  static AhpResult calculate(List<List<double>> pairwiseMatrix) {
    final int n = pairwiseMatrix.length;
    if (n == 0) {
      throw ArgumentError('Matrix perbandingan AHP tidak boleh kosong.');
    }

    final columnSums = List<double>.filled(n, 0.0);
    for (int j = 0; j < n; j++) {
      double sum = 0.0;
      for (int i = 0; i < n; i++) {
        sum += pairwiseMatrix[i][j];
      }
      columnSums[j] = sum;
    }

    final normalizedMatrix = List.generate(
      n,
      (_) => List<double>.filled(n, 0.0),
    );
    final weights = List<double>.filled(n, 0.0);

    for (int i = 0; i < n; i++) {
      double rowSum = 0.0;
      for (int j = 0; j < n; j++) {
        final normVal =
            columnSums[j] == 0 ? 0.0 : pairwiseMatrix[i][j] / columnSums[j];
        normalizedMatrix[i][j] = normVal;
        rowSum += normVal;
      }
      weights[i] = rowSum / n;
    }

    double lambdaSum = 0.0;
    for (int i = 0; i < n; i++) {
      double awRow = 0.0;
      for (int j = 0; j < n; j++) {
        awRow += pairwiseMatrix[i][j] * weights[j];
      }
      if (weights[i] > 0) {
        lambdaSum += awRow / weights[i];
      }
    }
    final double lambdaMax = lambdaSum / n;
    double rawCi = n <= 1 ? 0.0 : (lambdaMax - n) / (n - 1);
    if (rawCi < 0 && rawCi > -1e-9) {
      rawCi = 0.0;
    }

    final double ri = _randomIndexTable[n] ?? 0.90;
    final double cr = ri == 0.0 ? 0.0 : rawCi / ri;

    return AhpResult(
      pairwiseMatrix: pairwiseMatrix,
      columnSums: columnSums,
      normalizedMatrix: normalizedMatrix,
      weights: weights,
      lambdaMax: lambdaMax,
      ci: rawCi,
      ri: ri,
      cr: cr,
    );
  }
}

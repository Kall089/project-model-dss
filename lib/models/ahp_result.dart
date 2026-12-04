class AhpResult {
  final List<List<double>> pairwiseMatrix;
  final List<double> columnSums;
  final List<List<double>> normalizedMatrix;
  final List<double> weights;
  final double lambdaMax;
  final double ci;
  final double ri;
  final double cr;

  const AhpResult({
    required this.pairwiseMatrix,
    required this.columnSums,
    required this.normalizedMatrix,
    required this.weights,
    required this.lambdaMax,
    required this.ci,
    required this.ri,
    required this.cr,
  });

  bool get isValid => cr <= 0.10;
}

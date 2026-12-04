import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/tps_alternative.dart';

class AiPredictionResponse {
  final double r2score;
  final double maeC1;
  final double maeC4;
  final List<TpsAlternative> alternatives;
  const AiPredictionResponse({
    required this.r2score,
    required this.maeC1,
    required this.maeC4,
    required this.alternatives,
  });
}

class AiApiService {
  final String baseUrl;
  const AiApiService({this.baseUrl = 'http:127.0.0.1:8000'});

  Future<Map<String, dynamic>?> checkStatus() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/status'))
          .timeout(const Duration(seconds: 3));
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<AiPredictionResponse> predictDaily({
    required int musimAkademik,
    required bool isWeekend,
    required double curahHujanMm,
    required bool onlyCoreThree,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/predict'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'musim_akademik': musimAkademik,
            'akhir_pekan': isWeekend ? 1 : 0,
            'curah_hujan_mm': curahHujanMm,
            'only_core_three': onlyCoreThree,
          }),
        )
        .timeout(const Duration(seconds: 5));
    if (response.statusCode != 200) {
      throw Exception('Gagal memilih AI API (Status ${response.statusCode})');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final metrics = data['metrics'] as Map<String, dynamic>;
    final rawList = data['alternatives'] as List<dynamic>;

    final parsedAlternatives = rawList
        .map((item) => TpsAlternative.fromJson(item as Map<String, dynamic>))
        .toList();

    return AiPredictionResponse(
        r2score: (metrics['r2_score'] as num).toDouble(),
        maeC1: (metrics['mae_c1'] as num).toDouble(),
        maeC4: (metrics['mae_c4'] as num).toDouble(),
        alternatives: parsedAlternatives);
  }
}

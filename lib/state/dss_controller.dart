import 'package:flutter/foundation.dart';

import '../data/ai_api_service.dart';
import '../data/scenarios.dart';
import '../engine/ahp_engine.dart';
import '../engine/topsis_engine.dart';
import '../models/ahp_result.dart';
import '../models/criteria_model.dart';
import '../models/topsis_result.dart';
import '../models/tps_alternative.dart';

class DssController extends ChangeNotifier {
  final AiApiService _apiService;
  ScenarioPreset _selectedScenario = ScenarioPreset.normal;
  bool _includeExtendedTps = false;
  late List<TpsAlternative> _alternatives;

  List<double> _ahpPairs = List<double>.from(Scenarios.defaultAhpPairs);

  late AhpResult _ahpResult;
  late TopsisResult _topsisResult;
}

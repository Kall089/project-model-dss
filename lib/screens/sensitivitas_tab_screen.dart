import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../data/scenarios.dart';
import '../state/dss_controller.dart';

class SensitivitasTabScreen extends StatefulWidget {
  const SensitivitasTabScreen({super.key});

  @override
  State<SensitivitasTabScreen> createState() => _SensitivitasTabScreenState();
}

class _SensitivitasTabScreenState extends State<SensitivitasTabScreen> {
  int _selectedTurningCrit = 0;
  int _activePreset = -1; // -1 = AHP/custom, 0 = Volume, 1 = Jarak, 2 = Rata

  void _selectPreset(DssController ctrl, int idx) {
    setState(() => _activePreset = idx);
    switch (idx) {
      case 0:
        ctrl.applySensitivityFocus(0, focusWeight: 0.70);
        break;
      case 1:
        ctrl.applySensitivityFocus(2, focusWeight: 0.80);
        break;
      case 2:
        ctrl.applyEqualWeights();
        break;
      default:
        ctrl.resetSensitivityToAhp();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<DssController>();
    final baseRanks = {
      for (final r in ctrl.topsisResult.rankedAlternative)
        r.alternative.id: r.rank,
    };
    final simList = ctrl.sensitivityTopsisResult.rankedAlternative;
    final ahpW = ctrl.activeValidWeights;
    final simW = ctrl.sensitivityWeights;

    final isIdenticalOrder = simList.every(
      (r) => baseRanks[r.alternative.id] == r.rank,
    );

    final turningPoints = ctrl.computeTurningPoints(_selectedTurningCrit);
    final displayBars = simList.take(6).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Upper Vertical Pillar Chart Card + Inner Recessed Switcher (struktur layar tengah)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.surface, width: 1.4),
            boxShadow: AppTheme.softShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: AppColors.background,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.tune_rounded,
                      size: 18,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Simulasi Skor C*',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          isIdenticalOrder
                              ? 'Urutan stabil terhadap baseline AHP'
                              : 'Urutan prioritas bergeser dari baseline AHP',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: AppColors.background,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _selectPreset(ctrl, -1),
                      child: const SizedBox(
                        width: 36,
                        height: 36,
                        child: Icon(
                          Icons.refresh_rounded,
                          size: 18,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Inner recessed pill bar (seperti [Daily | Weekly | Monthly] di dalam kartu grafik)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    _InnerPresetTab(
                      label: 'Volume',
                      active: _activePreset == 0,
                      onTap: () => _selectPreset(ctrl, 0),
                    ),
                    _InnerPresetTab(
                      label: 'Jarak',
                      active: _activePreset == 1,
                      onTap: () => _selectPreset(ctrl, 1),
                    ),
                    _InnerPresetTab(
                      label: 'Rata',
                      active: _activePreset == 2,
                      onTap: () => _selectPreset(ctrl, 2),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Vertical Rounded Pillar Chart dengan callout bubble pada pemenang #1
              SizedBox(
                height: 162,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(displayBars.length, (i) {
                    final item = displayBars[i];
                    final isWinner = item.rank == 1;
                    final score = item.preferenceScore.clamp(0.0, 1.0);
                    final topScore = displayBars.first.preferenceScore
                        .clamp(0.05, 1.0);
                    final barRatio = (score / topScore).clamp(0.18, 1.0);

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (isWinner)
                              Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: AppColors.accentAmber
                                        .withValues(alpha: 0.4),
                                  ),
                                  boxShadow: AppTheme.softShadow,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    score.toStringAsFixed(3),
                                    style: AppTheme.mono(
                                      size: 10.5,
                                      weight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              )
                            else
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    score.toStringAsFixed(2),
                                    style: AppTheme.mono(
                                      size: 10,
                                      weight: FontWeight.w600,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ),
                              ),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              height: 94 * barRatio,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                gradient: isWinner
                                    ? LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          AppColors.accentAmber
                                              .withValues(alpha: 0.58),
                                          AppColors.warningSoft,
                                        ],
                                      )
                                    : LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          AppColors.criteriaColors[1]
                                              .withValues(alpha: 0.72),
                                          AppColors.primaryBlueSoft,
                                        ],
                                      ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.alternative.id,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: isWinner
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isWinner
                                    ? AppColors.textPrimary
                                    : AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Interactive Sliders Bento Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.surface, width: 1.4),
            boxShadow: AppTheme.softShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Atur Bobot Uji Manual',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              const Text(
                'Kriteria lain menyesuaikan otomatis agar total tetap 100%',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 12),
              for (int j = 0; j < 4; j++) ...[
                if (j > 0) const Divider(height: 14),
                _SensitivitySliderRow(
                  code: ctrl.criteria[j].code,
                  title: ctrl.criteria[j].name,
                  ahpWeight: ahpW[j],
                  simWeight: simW[j],
                  onChanged: (v) {
                    if (_activePreset != -1) {
                      setState(() => _activePreset = -1);
                    }
                    ctrl.updateSensitivityWeight(j, v);
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. Numbered Ranked List (struktur 01 | Pastel Squircle | Title | Score + Delta Pill)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.surface, width: 1.4),
            boxShadow: AppTheme.softShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Urutan Prioritas Uji',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isIdenticalOrder
                            ? AppColors.successSoft
                            : AppColors.warningSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isIdenticalOrder ? 'Stabil' : 'Bergeser',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: isIdenticalOrder
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              for (int i = 0; i < simList.length; i++) ...[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsets.only(left: 76, right: 18),
                    child: Divider(height: 1),
                  ),
                _NumberedSimRow(
                  rank: simList[i].rank,
                  code: simList[i].alternative.id,
                  name: simList[i].alternative.name,
                  score: simList[i].preferenceScore,
                  baseRank:
                      baseRanks[simList[i].alternative.id] ?? simList[i].rank,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. Titik Balik Urutan 1 (memakai Dark-Pill Segmented Bar seperti layar kanan referensi)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.surface, width: 1.4),
            boxShadow: AppTheme.softShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Titik balik urutan 1',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              const Text(
                'Klaster pemenang saat bobot satu kriteria digeser 0%–100%',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: List.generate(4, (j) {
                    final active = _selectedTurningCrit == j;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedTurningCrit = j),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            vertical: 8.5,
                            horizontal: 4,
                          ),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primaryBlue
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            Scenarios.shortCriteriaNames[j],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w600,
                              color:
                                  active ? Colors.white : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: turningPoints.map((pt) {
                  return Container(
                    width: 72,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${pt.weightPct.toStringAsFixed(0)}%',
                          style: AppTheme.mono(
                            size: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          pt.winnerShortName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InnerPresetTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _InnerPresetTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            boxShadow: active ? AppTheme.softShadow : null,
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              color: active ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SensitivitySliderRow extends StatelessWidget {
  final String code;
  final String title;
  final double ahpWeight;
  final double simWeight;
  final ValueChanged<double> onChanged;

  const _SensitivitySliderRow({
    required this.code,
    required this.title,
    required this.ahpWeight,
    required this.simWeight,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final diffPct = (simWeight - ahpWeight) * 100.0;
    final hasDiff = diffPct.abs() >= 0.15;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '$code · $title',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (hasDiff) ...[
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${diffPct > 0 ? "+" : ""}${diffPct.toStringAsFixed(1)}%',
                  style: AppTheme.mono(
                    size: 10.5,
                    weight: FontWeight.w700,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
            ],
            const SizedBox(width: 8),
            Text(
              '${(simWeight * 100).toStringAsFixed(1)}%',
              style: AppTheme.mono(size: 13.5, weight: FontWeight.w800),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7.5),
          ),
          child: Slider(
            value: simWeight.clamp(0.0, 1.0),
            min: 0.0,
            max: 1.0,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _NumberedSimRow extends StatelessWidget {
  final int rank;
  final String code;
  final String name;
  final double score;
  final int baseRank;

  const _NumberedSimRow({
    required this.rank,
    required this.code,
    required this.name,
    required this.score,
    required this.baseRank,
  });

  @override
  Widget build(BuildContext context) {
    final delta = baseRank - rank;
    final isFirst = rank == 1;

    final String deltaText;
    final Color deltaBg;
    final Color deltaFg;
    if (delta == 0) {
      deltaText = 'tetap';
      deltaBg = AppColors.background;
      deltaFg = AppColors.textMuted;
    } else if (delta > 0) {
      deltaText = '↗ +$delta';
      deltaBg = AppColors.successSoft;
      deltaFg = AppColors.success;
    } else {
      deltaText = '↘ ${delta.abs()}';
      deltaBg = AppColors.warningSoft;
      deltaFg = AppColors.warning;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Text(
              rank.toString().padLeft(2, '0'),
              style: AppTheme.mono(
                size: 11.5,
                weight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isFirst ? AppColors.warningSoft : AppColors.primaryBlueSoft,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(
              code,
              style: AppTheme.mono(
                size: 13,
                weight: FontWeight.w800,
                color: isFirst ? AppColors.warning : AppColors.primaryBlue,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Baseline AHP: #$baseRank',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                score.toStringAsFixed(4),
                style: AppTheme.mono(size: 14, weight: FontWeight.w800),
              ),
              const SizedBox(height: 3),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: deltaBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  deltaText,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: deltaFg,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

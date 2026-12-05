import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../data/scenarios.dart';
import '../state/dss_controller.dart';

class AhpTabScreen extends StatelessWidget {
  const AhpTabScreen({super.key});

  int _findOptionIndex(double val) {
    int best = 8;
    double minDiff = double.infinity;
    for (int i = 0; i < Scenarios.saatyScaleOptions.length; i++) {
      final d = (Scenarios.saatyScaleOptions[i].value - val).abs();
      if (d < minDiff) {
        minDiff = d;
        best = i;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<DssController>();
    final res = ctrl.ahpResult;
    final isValid = res.isValid;
    final suggestion = ctrl.ahpSuggestion;

    int maxIdx = 0;
    for (int i = 1; i < res.weights.length; i++) {
      if (res.weights[i] > res.weights[maxIdx]) maxIdx = i;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Upper Vertical Pillar Chart Card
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
                      Icons.bar_chart_rounded,
                      size: 19,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bobot Kriteria AHP',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                        SizedBox(height: 1),
                        Text(
                          'Proporsi vektor eigen C1–C4',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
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
                      onTap: ctrl.resetAhpToPreset,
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
              const SizedBox(height: 20),
              SizedBox(
                height: 168,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(4, (j) {
                    final w = res.weights[j].clamp(0.0, 1.0);
                    final isPeak = j == maxIdx;
                    final maxVal = res.weights[maxIdx].clamp(0.05, 1.0);
                    final barRatio = (w / maxVal).clamp(0.16, 1.0);

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 7),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (isPeak)
                              Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: AppColors.accentAmber
                                        .withValues(alpha: 0.35),
                                  ),
                                  boxShadow: AppTheme.softShadow,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '${(w * 100).toStringAsFixed(1)}%',
                                    style: AppTheme.mono(
                                      size: 11,
                                      weight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              )
                            else
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  '${(w * 100).toStringAsFixed(1)}%',
                                  style: AppTheme.mono(
                                    size: 10.5,
                                    weight: FontWeight.w600,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              height: 98 * barRatio,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                gradient: isPeak
                                    ? LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          AppColors.accentAmber
                                              .withValues(alpha: 0.55),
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
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              Scenarios.shortCriteriaNames[j],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: isPeak
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isPeak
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

        // 2. Lower Hero Consistency Card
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
                      Icons.verified_outlined,
                      size: 19,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rasio Konsistensi (CR)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 1),
                        Text(
                          'Valid apabila nilai CR ≤ 0,10',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  Text(
                    res.cr.toStringAsFixed(4),
                    style: const TextStyle(
                      fontSize: 32,
                      height: 1.05,
                      letterSpacing: -1.0,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isValid ? AppColors.primaryBlue : AppColors.danger,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isValid
                              ? Icons.check_rounded
                              : Icons.priority_high_rounded,
                          size: 13,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isValid ? 'Konsisten' : 'Melebihi 0,10',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _ComparisonProgressRow(
                label: 'CR saat ini',
                valueText: res.cr.toStringAsFixed(4),
                ratio: (res.cr / 0.20).clamp(0.03, 1.0),
                color: isValid ? AppColors.primaryBlue : AppColors.danger,
              ),
              const SizedBox(height: 10),
              _ComparisonProgressRow(
                label: 'Ambang batas Saaty',
                valueText: '0.1000',
                ratio: 0.50,
                color: AppColors.accentAmber.withValues(alpha: 0.65),
              ),
              const SizedBox(height: 12),
              Text(
                'λ maks ${res.lambdaMax.toStringAsFixed(4)}  ·  '
                'CI ${res.ci.toStringAsFixed(4)}  ·  '
                'RI ${res.ri.toStringAsFixed(2)}',
                style: AppTheme.mono(
                  size: 11.5,
                  weight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              if (!isValid && suggestion != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: AppColors.warningSoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Ubah ${suggestion.pairLabel} dari '
                          '${suggestion.currentText} → ${suggestion.suggestedText}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: ctrl.applyAhpSuggestion,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlue,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Terapkan',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. Pairwise Comparison Bento Container
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.56),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.surface, width: 1.4),
            boxShadow: AppTheme.softShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(10, 6, 10, 10),
                child: Text(
                  'Perbandingan Berpasangan (Saaty 1–9)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    for (int p = 0;
                        p < Scenarios.defaultPairIndices.length;
                        p++) ...[
                      if (p > 0) const Divider(height: 1),
                      _buildPairRow(context, ctrl, p),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. Matriks Perbandingan 4x4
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
                'Matriks Perbandingan 4×4',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              const Text(
                'Baris dibanding kolom · Σ adalah jumlah tiap kolom',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 14),
              _PairwiseMatrixTable(
                matrix: res.pairwiseMatrix,
                columnSums: res.columnSums,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPairRow(BuildContext context, DssController ctrl, int pairIdx) {
    final (leftIdx, rightIdx) = Scenarios.defaultPairIndices[pairIdx];
    final leftName = Scenarios.shortCriteriaNames[leftIdx];
    final rightName = Scenarios.shortCriteriaNames[rightIdx];
    final val = ctrl.ahpPairs[pairIdx];

    final optIdx = _findOptionIndex(val);
    final sliderPos = 16 - optIdx;
    final leftWins = val > 1.01;
    final rightWins = val < 0.99;

    void setBySliderPos(int pos) {
      final clamped = pos.clamp(0, 16);
      final newOptIdx = 16 - clamped;
      ctrl.updateAhpPair(pairIdx, Scenarios.saatyScaleOptions[newOptIdx].value);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: _CritPill(label: leftName, active: leftWins),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  'vs',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Flexible(
                child: _CritPill(label: rightName, active: rightWins),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _StepCircleBtn(
                icon: Icons.chevron_left_rounded,
                enabled: sliderPos > 0,
                onTap: () => setBySliderPos(sliderPos - 1),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CenterOriginSaatySlider(
                  position: sliderPos,
                  onChanged: setBySliderPos,
                ),
              ),
              const SizedBox(width: 8),
              _StepCircleBtn(
                icon: Icons.chevron_right_rounded,
                enabled: sliderPos < 16,
                onTap: () => setBySliderPos(sliderPos + 1),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  Scenarios.describeSaatyComparison(leftName, rightName, val),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  Scenarios.formatSaatyValue(val),
                  style: AppTheme.mono(
                    size: 12,
                    weight: FontWeight.w800,
                    color: AppColors.primaryBlue,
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

class _ComparisonProgressRow extends StatelessWidget {
  final String label;
  final String valueText;
  final double ratio;
  final Color color;

  const _ComparisonProgressRow({
    required this.label,
    required this.valueText,
    required this.ratio,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              valueText,
              style: AppTheme.mono(
                size: 12.5,
                weight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 5.5,
            backgroundColor: AppColors.background,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _CenterOriginSaatySlider extends StatelessWidget {
  final int position;
  final ValueChanged<int> onChanged;

  const _CenterOriginSaatySlider({
    required this.position,
    required this.onChanged,
  });

  void _handleDx(double dx, double width) {
    if (width <= 0) return;
    final ratio = (dx / width).clamp(0.0, 1.0);
    final nextPos = (ratio * 16).round().clamp(0, 16);
    if (nextPos != position) onChanged(nextPos);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _handleDx(d.localPosition.dx, w),
          onHorizontalDragUpdate: (d) => _handleDx(d.localPosition.dx, w),
          child: SizedBox(
            height: 30,
            width: w,
            child: CustomPaint(
              painter: _CenterOriginTickPainter(position: position),
            ),
          ),
        );
      },
    );
  }
}

class _CenterOriginTickPainter extends CustomPainter {
  final int position;
  const _CenterOriginTickPainter({required this.position});

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 10.0;
    final usableW = math.max(1.0, size.width - pad * 2);
    final cy = size.height / 2;

    final trackPaint = Paint()
      ..color = AppColors.surfaceSoft
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(pad, cy), Offset(size.width - pad, cy), trackPaint);

    final tickPaint = Paint()
      ..color = const Color(0xFFD5CFC3)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i <= 16; i++) {
      final x = pad + (i / 16.0) * usableW;
      final halfH = i == 8 ? 7.5 : 4.0;
      canvas.drawLine(Offset(x, cy - halfH), Offset(x, cy + halfH), tickPaint);
    }

    final centerX = pad + 0.5 * usableW;
    final thumbX = pad + (position / 16.0) * usableW;

    if ((thumbX - centerX).abs() > 1.0) {
      final activePaint = Paint()
        ..color = AppColors.primaryBlue
        ..strokeWidth = 3.8
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(centerX, cy), Offset(thumbX, cy), activePaint);
    }

    canvas.drawCircle(
      Offset(thumbX, cy),
      9.5,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(thumbX, cy),
      7.0,
      Paint()..color = AppColors.primaryBlue,
    );
  }

  @override
  bool shouldRepaint(covariant _CenterOriginTickPainter oldDelegate) =>
      oldDelegate.position != position;
}

class _StepCircleBtn extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _StepCircleBtn({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            size: 18,
            color: enabled ? AppColors.textPrimary : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _CritPill extends StatelessWidget {
  final String label;
  final bool active;

  const _CritPill({required this.label, required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: active ? AppColors.primaryBlue : AppColors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: active ? Colors.white : AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _PairwiseMatrixTable extends StatelessWidget {
  final List<List<double>> matrix;
  final List<double> columnSums;

  const _PairwiseMatrixTable({
    required this.matrix,
    required this.columnSums,
  });

  @override
  Widget build(BuildContext context) {
    const codes = ['C1', 'C2', 'C3', 'C4'];
    return Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          children: [
            const SizedBox(height: 30),
            for (final c in codes)
              Center(
                child: Text(
                  c,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
          ],
        ),
        for (int i = 0; i < 4; i++)
          TableRow(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  codes[i],
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              for (int j = 0; j < 4; j++)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  color: i == j ? AppColors.background : Colors.transparent,
                  alignment: Alignment.center,
                  child: Text(
                    Scenarios.formatSaatyValue(matrix[i][j]),
                    style: AppTheme.mono(
                      size: 13,
                      weight: i == j ? FontWeight.w500 : FontWeight.w700,
                      color:
                          i == j ? AppColors.textMuted : AppColors.textPrimary,
                    ),
                  ),
                ),
            ],
          ),
        TableRow(
          decoration: const BoxDecoration(
            border:
                Border(top: BorderSide(color: AppColors.border, width: 1.3)),
          ),
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'Σ',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            for (int j = 0; j < 4; j++)
              Center(
                child: Text(
                  columnSums[j].toStringAsFixed(2),
                  style: AppTheme.mono(
                    size: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

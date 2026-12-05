import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../state/dss_controller.dart';

class MatriksTabScreen extends StatelessWidget {
  const MatriksTabScreen({super.key});

  List<double> _computeDivisors(List<List<double>> xMatrix) {
    if (xMatrix.isEmpty) return List<double>.filled(4, 0.0);
    final n = xMatrix.first.length;
    return List<double>.generate(n, (j) {
      double sumSq = 0.0;
      for (final row in xMatrix) {
        sumSq += row[j] * row[j];
      }
      return math.sqrt(sumSq);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<DssController>();
    final topsis = ctrl.topsisResult;
    final alts = topsis.alternatives;
    final weights = topsis.weightUsed;
    final divisors = _computeDivisors(topsis.decisionMatrix);
    final topOne = topsis.rankedAlternative.isNotEmpty
        ? topsis.rankedAlternative.first
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Hero Relative Closeness Card (struktur $124,500 + pil biru + tombol bulat ↗)
        if (topOne != null)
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
                        Icons.emoji_events_outlined,
                        size: 19,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Kedekatan Relatif (C*)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${alts.length} klaster · CR ${ctrl.ahpResult.cr.toStringAsFixed(4)}',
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
                        onTap: () {
                          Clipboard.setData(
                            ClipboardData(text: ctrl.exportMatrixReport()),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Ringkasan tabel TOPSIS disalin ke clipboard.',
                              ),
                            ),
                          );
                        },
                        child: const SizedBox(
                          width: 38,
                          height: 38,
                          child: Icon(
                            Icons.copy_rounded,
                            size: 17,
                            color: AppColors.textPrimary,
                          ),
                        ),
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
                      topOne.preferenceScore.toStringAsFixed(4),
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
                        color: AppColors.primaryBlue,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '#1 ${topOne.alternative.shortName}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                for (int i = 0;
                    i < math.min(3, topsis.rankedAlternative.length);
                    i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _TopScoreProgressRow(
                    label:
                        '${topsis.rankedAlternative[i].alternative.id} ${topsis.rankedAlternative[i].alternative.shortName}',
                    score: topsis.rankedAlternative[i].preferenceScore,
                    isFirst: i == 0,
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 14),

        // 2. Lima Tahapan Matriks TOPSIS dalam kartu 28px yang rapi
        _StepMatrixCard(
          stepNumber: '01',
          title: 'Matriks keputusan X',
          formula: 'X = [x_ij] dari basis data TPS',
          child: _FourColumnMatrixTable(
            topHeaderLabel: 'Klaster',
            subHeaderRow: const ['tipe', 'benefit', 'benefit', 'cost', 'cost'],
            rows: List.generate(alts.length, (i) {
              final x = topsis.decisionMatrix[i];
              return (
                label: '${alts[i].id} ${alts[i].shortName}',
                cells: [
                  x[0].toStringAsFixed(0),
                  x[1].toStringAsFixed(0),
                  x[2].toStringAsFixed(1),
                  x[3].toStringAsFixed(0),
                ],
              );
            }),
          ),
        ),
        const SizedBox(height: 14),
        _StepMatrixCard(
          stepNumber: '02',
          title: 'Normalisasi R',
          formula: 'r_ij = x_ij / √Σx_ij²',
          child: _FourColumnMatrixTable(
            topHeaderLabel: 'Klaster',
            rows: List.generate(alts.length, (i) {
              return (
                label: '${alts[i].id} ${alts[i].shortName}',
                cells: topsis.normalizedMatrix[i]
                    .map((v) => v.toStringAsFixed(4))
                    .toList(),
              );
            }),
            footerRow: (
              label: '√Σx²',
              cells: divisors.map((d) => d.toStringAsFixed(2)).toList(),
            ),
          ),
        ),
        const SizedBox(height: 14),
        _StepMatrixCard(
          stepNumber: '03',
          title: 'Matriks terbobot V',
          formula: 'v_ij = w_j · r_ij',
          child: _FourColumnMatrixTable(
            topHeaderLabel: 'Klaster',
            weightHeaderCells:
                weights.map((w) => w.toStringAsFixed(4)).toList(),
            rows: List.generate(alts.length, (i) {
              return (
                label: '${alts[i].id} ${alts[i].shortName}',
                cells: topsis.weightedMatrix[i]
                    .map((v) => v.toStringAsFixed(4))
                    .toList(),
              );
            }),
          ),
        ),
        const SizedBox(height: 14),
        _StepMatrixCard(
          stepNumber: '04',
          title: 'Solusi Ideal PIS (A+) & NIS (A-)',
          formula: 'benefit: A+ maks · cost: A+ min',
          child: Column(
            children: [
              const Row(
                children: [
                  SizedBox(width: 36),
                  Expanded(child: _RightHead('C1')),
                  Expanded(child: _RightHead('C2')),
                  Expanded(child: _RightHead('C3')),
                  Expanded(child: _RightHead('C4')),
                ],
              ),
              const SizedBox(height: 8),
              _IdealRow(
                label: 'A+',
                values: topsis.idealPositive,
                bg: AppColors.successSoft.withValues(alpha: 0.7),
                fg: AppColors.success,
              ),
              const SizedBox(height: 6),
              _IdealRow(
                label: 'A-',
                values: topsis.idealNegative,
                bg: AppColors.warningSoft,
                fg: AppColors.warning,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _StepMatrixCard(
          stepNumber: '05',
          title: 'Jarak Euclidean (D+, D-) & Skor C*',
          formula: 'C_i* = D_i- / (D_i+ + D_i-)',
          child: Column(
            children: [
              for (int i = 0; i < topsis.rankedAlternative.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                Builder(
                  builder: (_) {
                    final item = topsis.rankedAlternative[i];
                    final isTop = item.rank == 1;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: Text(
                              item.rank.toString().padLeft(2, '0'),
                              style: AppTheme.mono(
                                size: 11.5,
                                weight: FontWeight.w700,
                                color: isTop
                                    ? AppColors.primaryBlue
                                    : AppColors.textMuted,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${item.alternative.id} · ${item.alternative.shortName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'D+ ${item.distancePositive.toStringAsFixed(4)}  ·  '
                                  'D- ${item.distanceNegative.toStringAsFixed(4)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.mono(
                                    size: 11,
                                    weight: FontWeight.w500,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isTop
                                  ? AppColors.primaryBlueSoft
                                  : AppColors.background,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              item.preferenceScore.toStringAsFixed(4),
                              style: AppTheme.mono(
                                size: 12.5,
                                weight: FontWeight.w800,
                                color: isTop
                                    ? AppColors.primaryBlue
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _TopScoreProgressRow extends StatelessWidget {
  final String label;
  final double score;
  final bool isFirst;

  const _TopScoreProgressRow({
    required this.label,
    required this.score,
    required this.isFirst,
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
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              score.toStringAsFixed(4),
              style: AppTheme.mono(
                size: 12.5,
                weight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: score.clamp(0.02, 1.0),
            minHeight: 5.5,
            backgroundColor: AppColors.background,
            valueColor: AlwaysStoppedAnimation<Color>(
              isFirst
                  ? AppColors.primaryBlue
                  : AppColors.accentAmber.withValues(alpha: 0.7),
            ),
          ),
        ),
      ],
    );
  }
}

class _StepMatrixCard extends StatelessWidget {
  final String stepNumber;
  final String title;
  final String formula;
  final Widget child;

  const _StepMatrixCard({
    required this.stepNumber,
    required this.title,
    required this.formula,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  stepNumber,
                  style: AppTheme.mono(
                    size: 12,
                    weight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      formula,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.mono(
                        size: 11,
                        weight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _FourColumnMatrixTable extends StatelessWidget {
  final String topHeaderLabel;
  final List<String>? subHeaderRow;
  final List<String>? weightHeaderCells;
  final List<({String label, List<String> cells})> rows;
  final ({String label, List<String> cells})? footerRow;

  const _FourColumnMatrixTable({
    required this.topHeaderLabel,
    this.subHeaderRow,
    this.weightHeaderCells,
    required this.rows,
    this.footerRow,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 4,
              child: Text(
                topHeaderLabel,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            const Expanded(flex: 3, child: _RightHead('C1')),
            const Expanded(flex: 3, child: _RightHead('C2')),
            const Expanded(flex: 3, child: _RightHead('C3')),
            const Expanded(flex: 3, child: _RightHead('C4')),
          ],
        ),
        if (subHeaderRow != null) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                flex: 4,
                child: Text(
                  subHeaderRow![0],
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              for (int j = 1; j <= 4; j++)
                Expanded(
                  flex: 3,
                  child: Text(
                    subHeaderRow![j],
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: subHeaderRow![j] == 'benefit'
                          ? AppColors.success
                          : AppColors.warning,
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (weightHeaderCells != null) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              const Expanded(
                flex: 4,
                child: Text(
                  'w_j',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
              for (final w in weightHeaderCells!)
                Expanded(
                  flex: 3,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      w,
                      style: AppTheme.mono(
                        size: 11.5,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
        const Divider(height: 16),
        for (int i = 0; i < rows.length; i++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Text(
                    rows[i].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                for (final cell in rows[i].cells)
                  Expanded(
                    flex: 3,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        cell,
                        style: AppTheme.mono(size: 12.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (i < rows.length - 1) const Divider(height: 8),
        ],
        if (footerRow != null) ...[
          const Divider(height: 16),
          Row(
            children: [
              Expanded(
                flex: 4,
                child: Text(
                  footerRow!.label,
                  style: AppTheme.mono(
                    size: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              for (final cell in footerRow!.cells)
                Expanded(
                  flex: 3,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      cell,
                      style: AppTheme.mono(
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _RightHead extends StatelessWidget {
  final String text;
  const _RightHead(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.right,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        color: AppColors.textMuted,
      ),
    );
  }
}

class _IdealRow extends StatelessWidget {
  final String label;
  final List<double> values;
  final Color bg;
  final Color fg;

  const _IdealRow({
    required this.label,
    required this.values,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              label,
              style:
                  AppTheme.mono(size: 12.5, weight: FontWeight.w800, color: fg),
            ),
          ),
          for (final v in values)
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  v.toStringAsFixed(4),
                  style: AppTheme.mono(
                    size: 12,
                    weight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

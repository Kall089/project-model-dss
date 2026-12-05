import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/tps_alternative.dart';

/// Baris ringkas 4 kriteria (C1–C4) dalam satu garis sejajar sama lebar.
class CriteriaMetricStrip extends StatelessWidget {
  final TpsAlternative tps;
  final bool dense;
  final bool bordered;

  const CriteriaMetricStrip({
    super.key,
    required this.tps,
    this.dense = false,
    this.bordered = true,
  });

  @override
  Widget build(BuildContext context) {
    final status = tps.fillStatus;
    final cells = <_MetricData>[
      _MetricData(
        'Volume',
        '${tps.c1Volume.toStringAsFixed(0)}%',
        AppColors.statusFg(status),
      ),
      _MetricData('Kepadatan', '${tps.c2Density.toStringAsFixed(0)}/5', null),
      _MetricData('Jarak', '${tps.c3Distance.toStringAsFixed(1)} km', null),
      _MetricData('Akses', '${tps.c4Congestion.toStringAsFixed(0)}/5', null),
    ];

    return Container(
      padding: EdgeInsets.symmetric(vertical: dense ? 8 : 9),
      decoration: BoxDecoration(
        color: bordered ? AppColors.background : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: bordered ? Border.all(color: AppColors.border, width: 0.8) : null,
      ),
      child: Row(
        children: [
          for (int i = 0; i < cells.length; i++) ...[
            if (i > 0)
              Container(width: 1, height: 24, color: AppColors.border),
            Expanded(
              child: _MetricCell(
                data: cells[i],
                dense: dense,
                alignStart: !bordered,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricData {
  final String label;
  final String value;
  final Color? accent;
  const _MetricData(this.label, this.value, this.accent);
}

class _MetricCell extends StatelessWidget {
  final _MetricData data;
  final bool dense;
  final bool alignStart;

  const _MetricCell({
    required this.data,
    required this.dense,
    required this.alignStart,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: alignStart ? 10 : 6,
        right: 6,
      ),
      child: Column(
        crossAxisAlignment:
            alignStart ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Text(
            data.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              data.value,
              maxLines: 1,
              style: AppTheme.mono(
                size: dense ? 12.5 : 13.5,
                weight: FontWeight.w700,
                color: data.accent ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

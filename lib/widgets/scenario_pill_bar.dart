import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/tps_alternative.dart';

class FillStatusBadge extends StatelessWidget {
  final FillStatus status;
  final String? customText;

  const FillStatusBadge({
    super.key,
    required this.status,
    this.customText,
  });

  String get _defaultLabel {
    switch (status) {
      case FillStatus.kritis:
        return 'Kritis';
      case FillStatus.tinggi:
        return 'Tinggi';
      case FillStatus.normal:
        return 'Normal';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.statusBg(status),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        customText ?? _defaultLabel,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: AppColors.statusFg(status),
        ),
      ),
    );
  }
}

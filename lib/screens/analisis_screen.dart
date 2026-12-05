import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../state/dss_controller.dart';
import '../widgets/storage_info_sheet.dart';
import 'ahp_tab_screen.dart';
import 'matriks_tab_screen.dart';
import 'sensitivitas_tab_screen.dart';

class AnalisisScreen extends StatelessWidget {
  const AnalisisScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<DssController>();
    final sub = ctrl.analysisSubTab;

    const tabs = ['Bobot', 'Matriks', 'Sensitivitas'];

    return Stack(
      children: [
        // Ambient radial wash memakai warna bawaan aplikasi
        Positioned.fill(
          child: IgnorePointer(
            child: Stack(
              children: [
                Positioned(
                  top: 60,
                  right: -85,
                  child: Container(
                    width: 310,
                    height: 310,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.accentAmber.withValues(alpha: 0.20),
                          AppColors.warningSoft.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 220,
                  left: -95,
                  child: Container(
                    width: 330,
                    height: 330,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.primaryBlueSoft.withValues(alpha: 0.85),
                          AppColors.primaryBlueSoft.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 34),
              children: [
                Row(
                  children: [
                    _TopCircleIconBtn(
                      icon: Icons.chevron_left_rounded,
                      onTap: () => ctrl.setTab(0),
                    ),
                    const Expanded(
                      child: Text(
                        'Analisis Keputusan',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          letterSpacing: -0.4,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    _TopCircleIconBtn(
                      icon: Icons.more_horiz_rounded,
                      showDot: ctrl.isMysqlConnected,
                      onTap: () => showStorageInfoSheet(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Pil sub-tab Analisis (aktif menggunakan primaryBlue)
                Row(
                  children: [
                    for (int i = 0; i < tabs.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => ctrl.setAnalysisSubTab(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 8,
                            ),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: sub == i
                                  ? AppColors.primaryBlue
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: sub == i
                                    ? AppColors.primaryBlue
                                    : AppColors.border,
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              tabs[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight:
                                    sub == i ? FontWeight.w700 : FontWeight.w600,
                                color: sub == i
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 18),

                if (sub == 0)
                  const AhpTabScreen()
                else if (sub == 1)
                  const MatriksTabScreen()
                else
                  const SensitivitasTabScreen(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TopCircleIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool showDot;

  const _TopCircleIconBtn({
    required this.icon,
    required this.onTap,
    this.showDot = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(
        side: BorderSide(color: AppColors.border, width: 0.8),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 20, color: AppColors.textPrimary),
              if (showDot)
                Positioned(
                  top: 9,
                  right: 9,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

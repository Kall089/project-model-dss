import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../state/dss_controller.dart';
import '../widgets/tps_form_sheet.dart';
import 'analisis_screen.dart';
import 'beranda_screen.dart';
import 'data_screen.dart';
import 'peta_screen.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  Widget _buildActivePage(int tabIndex) {
    switch (tabIndex) {
      case 0:
        return const BerandaScreen();
      case 1:
        return const PetaScreen();
      case 2:
        return const DataScreen();
      default:
        return const AnalisisScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<DssController>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;

        if (isDesktop) {
          return Scaffold(
            body: Row(
              children: [
                _DesktopSidebar(
                  currentTab: ctrl.currentTab,
                  onSelectTab: ctrl.setTab,
                  onAddTap: () => showTpsFormSheet(context),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: _buildActivePage(ctrl.currentTab)),
              ],
            ),
          );
        }

        return Scaffold(
          body: SafeArea(
            top: ctrl.currentTab != 1,
            bottom: false,
            child: _buildActivePage(ctrl.currentTab),
          ),
          bottomNavigationBar: _MobileBottomBar(
            currentTab: ctrl.currentTab,
            onSelectTab: ctrl.setTab,
            onAddTap: () => showTpsFormSheet(context),
          ),
        );
      },
    );
  }
}

class _MobileBottomBar extends StatelessWidget {
  final int currentTab;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onAddTap;

  const _MobileBottomBar({
    required this.currentTab,
    required this.onSelectTab,
    required this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: EdgeInsets.only(
        top: 8,
        bottom: MediaQuery.of(context).padding.bottom + 8,
        left: 8,
        right: 8,
      ),
      child: Row(
        children: [
          Expanded(
            child: _NavItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home_rounded,
              label: 'Beranda',
              isSelected: currentTab == 0,
              onTap: () => onSelectTab(0),
            ),
          ),
          Expanded(
            child: _NavItem(
              icon: Icons.map_outlined,
              activeIcon: Icons.map_rounded,
              label: 'Peta',
              isSelected: currentTab == 1,
              onTap: () => onSelectTab(1),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: GestureDetector(
              onTap: onAddTap,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.darkPill,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.background, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
          ),
          Expanded(
            child: _NavItem(
              icon: Icons.notes_rounded,
              activeIcon: Icons.notes_rounded,
              label: 'Data',
              isSelected: currentTab == 2,
              onTap: () => onSelectTab(2),
            ),
          ),
          Expanded(
            child: _NavItem(
              icon: Icons.bar_chart_outlined,
              activeIcon: Icons.bar_chart_rounded,
              label: 'Analisis',
              isSelected: currentTab == 3,
              onTap: () => onSelectTab(3),
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  final int currentTab;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onAddTap;

  const _DesktopSidebar({
    required this.currentTab,
    required this.onSelectTab,
    required this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 84,
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryBlue,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.delete_outline, color: Colors.white),
          ),
          const SizedBox(height: 18),
          GestureDetector(
            onTap: onAddTap,
            child: Column(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: AppColors.accentAmber,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add, color: AppColors.darkPill),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tambah',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          _NavItem(
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
            label: 'Beranda',
            isSelected: currentTab == 0,
            onTap: () => onSelectTab(0),
          ),
          const SizedBox(height: 14),
          _NavItem(
            icon: Icons.map_outlined,
            activeIcon: Icons.map_rounded,
            label: 'Peta',
            isSelected: currentTab == 1,
            onTap: () => onSelectTab(1),
          ),
          const SizedBox(height: 14),
          _NavItem(
            icon: Icons.notes_rounded,
            activeIcon: Icons.notes_rounded,
            label: 'Data',
            isSelected: currentTab == 2,
            onTap: () => onSelectTab(2),
          ),
          const SizedBox(height: 14),
          _NavItem(
            icon: Icons.bar_chart_outlined,
            activeIcon: Icons.bar_chart_rounded,
            label: 'Analisis',
            isSelected: currentTab == 3,
            onTap: () => onSelectTab(3),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = isSelected ? AppColors.primaryBlue : AppColors.textMuted;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color:
                    isSelected ? AppColors.primaryBlueSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Icon(isSelected ? activeIcon : icon, color: fg, size: 22),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

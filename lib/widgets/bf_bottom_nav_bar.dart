import 'package:flutter/material.dart';

import '../core/l10n/app_localizations.dart';
import '../core/theme/app_theme.dart';

class BfBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const BfBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = [
      (icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: l10n.tr('home')),
      (icon: Icons.search_outlined, activeIcon: Icons.search_rounded, label: l10n.tr('search')),
      (icon: Icons.favorite_outline, activeIcon: Icons.favorite_rounded, label: l10n.tr('favorites')),
      (icon: Icons.home_work_outlined, activeIcon: Icons.home_work_rounded, label: l10n.tr('myListings')),
      (icon: Icons.person_outline, activeIcon: Icons.person_rounded, label: l10n.tr('profile')),
    ];

    final activeBg = isDark
        ? const Color(0xFF3B82F6).withValues(alpha: 0.18)
        : AppTheme.navy.withValues(alpha: 0.09);
    final activeFg = isDark ? const Color(0xFF60A5FA) : AppTheme.navy;
    final inactiveFg = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final indicatorColor = isDark ? const Color(0xFF14B8A6) : AppTheme.teal;

    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkSurface : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isDark ? const Color(0xFF24324D) : const Color(0xFFE2E8F0),
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.35)
                      : AppTheme.navy.withValues(alpha: 0.11),
                  blurRadius: 22,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == currentIndex,
                      label: items[i].label,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: Key('bottom_nav_tab_$i'),
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => onTap(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
                            decoration: BoxDecoration(
                              color: i == currentIndex ? activeBg : Colors.transparent,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  width: i == currentIndex ? 18 : 0,
                                  height: 3,
                                  margin: const EdgeInsets.only(bottom: 3),
                                  decoration: BoxDecoration(
                                    color: i == currentIndex ? indicatorColor : Colors.transparent,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                                Icon(
                                  i == currentIndex ? items[i].activeIcon : items[i].icon,
                                  size: 22,
                                  color: i == currentIndex ? activeFg : inactiveFg,
                                ),
                                const SizedBox(height: 1),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    items[i].label,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: TextStyle(
                                      fontFamily: 'LINESeedSansTH',
                                      fontSize: 10.5,
                                      height: 1.1,
                                      fontWeight: i == currentIndex ? FontWeight.w700 : FontWeight.w500,
                                      color: i == currentIndex ? activeFg : inactiveFg,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

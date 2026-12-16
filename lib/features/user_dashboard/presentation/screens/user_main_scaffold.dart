import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../diet_plans/presentation/screens/user_diet_plan_screen.dart';
import '../../../help_requests/presentation/screens/user_get_help_screen.dart';
import '../../../meals/presentation/screens/user_progress_screen.dart';
import '../widgets/user_notifications_sheet.dart';
import 'user_care_hub_screen.dart';
import 'user_today_screen.dart';

class UserMainScaffold extends ConsumerStatefulWidget {
  final int initialIndex;

  const UserMainScaffold({super.key, this.initialIndex = 0});

  @override
  ConsumerState<UserMainScaffold> createState() => _UserMainScaffoldState();
}

class _UserMainScaffoldState extends ConsumerState<UserMainScaffold> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    if (_currentIndex > 4) _currentIndex = 0;
  }

  @override
  void didUpdateWidget(covariant UserMainScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialIndex != widget.initialIndex) {
      _currentIndex = widget.initialIndex;
    }
  }

  void _onSelectTab(int index) {
    if (_currentIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(
      currentUserModelProvider.select((a) => a.value),
    );

    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 900;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    const surfaceColor = AppColors.surfaceLight;
    const borderColor = AppColors.borderLight;
    const primaryColor = AppColors.primaryLight;
    const secondaryTextColor = AppColors.secondaryTextLight;

    final tabs = <Widget>[
      RepaintBoundary(
        child: UserTodayScreen(
          onNavigateToPlan: () => _onSelectTab(1),
          onNavigateToProfile: () => context.push('/app/settings'),
        ),
      ),
      const RepaintBoundary(child: UserDietPlanScreen()),
      const RepaintBoundary(child: UserProgressScreen()),
      const RepaintBoundary(child: UserCareHubScreen()),
      const RepaintBoundary(child: UserGetHelpScreen()),
    ];

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: isDesktop
          ? PreferredSize(
              preferredSize: const Size.fromHeight(76),
              child: Container(
                decoration: BoxDecoration(
                  color: surfaceColor,
                  border: const Border(
                    bottom: BorderSide(color: borderColor, width: 1.2),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A382E4B),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1240),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Row(
                          children: [
                            // 1. Brand & Tagline with Circular Logo
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  margin: const EdgeInsets.only(right: 12),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFFDFBA63),
                                      width: 1.8,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x20060A12),
                                        blurRadius: 8,
                                        offset: Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: ClipOval(
                                    child: Image.asset(
                                      'assets/images/diet2dine_logo.png',
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      AppConstants.appName,
                                      style: AppTypography.serifHeading(
                                        fontSize: 26,
                                        color: primaryColor,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      AppConstants.tagline,
                                      style: AppTypography.caption(
                                        fontSize: 12,
                                        color: secondaryTextColor,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            const SizedBox(width: 24),

                            // 2. Centered Desktop Navigation: Home, Foods & Plan, Progress, Health & Care, Help
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _buildDesktopNavLink(
                                      label: 'Home',
                                      icon: Icons.home_rounded,
                                      isSelected: _currentIndex == 0,
                                      onTap: () => _onSelectTab(0),
                                      primaryColor: primaryColor,
                                      secondaryColor: secondaryTextColor,
                                      isDark: false,
                                    ),
                                    const SizedBox(width: 8),
                                    _buildDesktopNavLink(
                                      label: 'Foods & Plan',
                                      icon: Icons.restaurant_rounded,
                                      isSelected: _currentIndex == 1,
                                      onTap: () => _onSelectTab(1),
                                      primaryColor: primaryColor,
                                      secondaryColor: secondaryTextColor,
                                      isDark: false,
                                    ),
                                    const SizedBox(width: 8),
                                    _buildDesktopNavLink(
                                      label: 'Progress',
                                      icon: Icons.bar_chart_rounded,
                                      isSelected: _currentIndex == 2,
                                      onTap: () => _onSelectTab(2),
                                      primaryColor: primaryColor,
                                      secondaryColor: secondaryTextColor,
                                      isDark: false,
                                    ),
                                    const SizedBox(width: 8),
                                    _buildDesktopNavLink(
                                      label: 'Health & Care',
                                      icon: Icons.health_and_safety_rounded,
                                      isSelected: _currentIndex == 3,
                                      onTap: () => _onSelectTab(3),
                                      primaryColor: primaryColor,
                                      secondaryColor: secondaryTextColor,
                                      isDark: false,
                                    ),
                                    const SizedBox(width: 8),
                                    _buildDesktopNavLink(
                                      label: 'Help',
                                      icon: Icons.chat_bubble_rounded,
                                      isSelected: _currentIndex == 4,
                                      onTap: () => _onSelectTab(4),
                                      primaryColor: primaryColor,
                                      secondaryColor: secondaryTextColor,
                                      isDark: false,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(width: 16),

                            // 3. Top-Right User Profile & Settings Action
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (user?.isAdmin == true) ...[
                                  OutlinedButton.icon(
                                    onPressed: () => context.go('/care/overview'),
                                    icon: const Icon(
                                      Icons.admin_panel_settings_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Admin Portal'),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 38),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                ],
                                const NotificationsBellButton(),
                                const SizedBox(width: 6),
                                InkWell(
                                  onTap: () => context.push('/app/settings'),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    height: 38,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.selectedSurfaceLight,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: primaryColor.withValues(alpha: 0.6),
                                        width: 1.2,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.person_rounded,
                                          size: 18,
                                          color: primaryColor,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          user?.displayName.split(' ').first ??
                                              'Profile',
                                          style: AppTypography.button(
                                            fontSize: 14,
                                            color: primaryColor,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : null,
      // Smooth lightweight fade/micro-lift switcher preserving each tab's state
      body: Stack(
        fit: StackFit.expand,
        children: List.generate(tabs.length, (idx) {
          final isSelected = idx == _currentIndex;
          return IgnorePointer(
            ignoring: !isSelected,
            child: AnimatedOpacity(
              opacity: isSelected ? 1.0 : 0.0,
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              child: AnimatedSlide(
                offset: isSelected || reduceMotion
                    ? Offset.zero
                    : const Offset(0, 0.012),
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                child: Offstage(
                  offstage: !isSelected,
                  child: tabs[idx],
                ),
              ),
            ),
          );
        }),
      ),
      // Fast hardware-friendly frosted pill capsule (no expensive BackdropFilter blur lag)
      bottomNavigationBar: isDesktop
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Container(
                      height: 62,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.96),
                            const Color(0xFFEDF1EE).withValues(alpha: 0.94),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.95),
                          width: 1.4,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x200F172A),
                            blurRadius: 20,
                            offset: Offset(0, 7),
                          ),
                          BoxShadow(
                            color: Color(0x0D0F172A),
                            blurRadius: 5,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          _FloatingNavPillItem(
                            index: 0,
                            currentIndex: _currentIndex,
                            icon: Icons.home_rounded,
                            tooltip: 'Home',
                            onTap: () => _onSelectTab(0),
                          ),
                          _FloatingNavPillItem(
                            index: 1,
                            currentIndex: _currentIndex,
                            icon: Icons.restaurant_rounded,
                            tooltip: 'Foods & Plan',
                            onTap: () => _onSelectTab(1),
                          ),
                          _FloatingNavPillItem(
                            index: 2,
                            currentIndex: _currentIndex,
                            icon: Icons.bar_chart_rounded,
                            tooltip: 'Progress',
                            onTap: () => _onSelectTab(2),
                          ),
                          _FloatingNavPillItem(
                            index: 3,
                            currentIndex: _currentIndex,
                            icon: Icons.health_and_safety_rounded,
                            tooltip: 'Health & Care',
                            onTap: () => _onSelectTab(3),
                          ),
                          _FloatingNavPillItem(
                            index: 4,
                            currentIndex: _currentIndex,
                            icon: Icons.chat_bubble_rounded,
                            tooltip: 'Help',
                            onTap: () => _onSelectTab(4),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildDesktopNavLink({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    required Color primaryColor,
    required Color secondaryColor,
    required bool isDark,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark
                  ? AppColors.selectedSurfaceDark
                  : AppColors.selectedSurfaceLight)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: isSelected
              ? Border.all(color: primaryColor.withValues(alpha: 0.5), width: 1.2)
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? primaryColor : secondaryColor,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppTypography.button(
                fontSize: 15,
                color: isSelected ? primaryColor : secondaryColor,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingNavPillItem extends StatelessWidget {
  final int index;
  final int currentIndex;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _FloatingNavPillItem({
    required this.index,
    required this.currentIndex,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = index == currentIndex;
    final activePillBg = const Color(0xFFD5D8D4).withValues(alpha: 0.85);
    const activeIconColor = Color(0xFF1F2421);
    const inactiveIconColor = Color(0xFF606662);

    return Expanded(
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(999),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              height: 50,
              decoration: BoxDecoration(
                color: isSelected ? activePillBg : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Center(
                child: AnimatedScale(
                  scale: isSelected ? 1.08 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    icon,
                    size: 24,
                    color: isSelected ? activeIconColor : inactiveIconColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

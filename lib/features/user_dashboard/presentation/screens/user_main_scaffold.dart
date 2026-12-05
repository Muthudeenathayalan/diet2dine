import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../diet_plans/presentation/screens/user_diet_plan_screen.dart';
import '../../../help_requests/presentation/screens/user_get_help_screen.dart';
import '../../../meals/presentation/screens/user_progress_screen.dart';
import 'user_details_screen.dart';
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
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserModelProvider).value;

    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 900;

    const surfaceColor = AppColors.surfaceLight;
    const borderColor = AppColors.borderLight;
    const primaryColor = AppColors.primaryLight;
    const secondaryTextColor = AppColors.secondaryTextLight;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: isDesktop
          ? PreferredSize(
              preferredSize: const Size.fromHeight(76),
              child: Container(
                decoration: BoxDecoration(
                  color: surfaceColor,
                  border: Border(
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

                            // 2. Centered Desktop Navigation with Overflow Protection
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _buildDesktopNavLink(
                                      label: 'Today',
                                      icon: Icons.wb_sunny_rounded,
                                      isSelected: _currentIndex == 0,
                                      onTap: () => _onSelectTab(0),
                                      primaryColor: primaryColor,
                                      secondaryColor: secondaryTextColor,
                                      isDark: false,
                                    ),
                                    const SizedBox(width: 8),
                                    _buildDesktopNavLink(
                                      label: 'My Plan',
                                      icon: Icons.calendar_month_rounded,
                                      isSelected: _currentIndex == 1,
                                      onTap: () => _onSelectTab(1),
                                      primaryColor: primaryColor,
                                      secondaryColor: secondaryTextColor,
                                      isDark: false,
                                    ),
                                    const SizedBox(width: 8),
                                    _buildDesktopNavLink(
                                      label: 'Progress',
                                      icon: Icons.insights_rounded,
                                      isSelected: _currentIndex == 2,
                                      onTap: () => _onSelectTab(2),
                                      primaryColor: primaryColor,
                                      secondaryColor: secondaryTextColor,
                                      isDark: false,
                                    ),
                                    const SizedBox(width: 8),
                                    _buildDesktopNavLink(
                                      label: 'Get Help',
                                      icon: Icons.chat_bubble_rounded,
                                      isSelected: _currentIndex == 3,
                                      onTap: () => _onSelectTab(3),
                                      primaryColor: primaryColor,
                                      secondaryColor: secondaryTextColor,
                                      isDark: false,
                                    ),
                                    const SizedBox(width: 8),
                                    _buildDesktopNavLink(
                                      label: 'My Details',
                                      icon: Icons.assignment_rounded,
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

                            // 3. Cleanly Spaced Top-Right User Profile Action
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
                                // Profile / Settings Avatar Button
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
                                        Icon(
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
      body: IndexedStack(
        index: _currentIndex,
        children: [
          UserTodayScreen(
            onNavigateToPlan: () => _onSelectTab(1),
            onNavigateToProfile: () => context.push('/app/settings'),
          ),
          const UserDietPlanScreen(),
          const UserProgressScreen(),
          const UserGetHelpScreen(),
          const UserDetailsScreen(),
        ],
      ),
      bottomNavigationBar: isDesktop
          ? null
          : Container(
              decoration: BoxDecoration(
                color: surfaceColor,
                border: Border(top: BorderSide(color: borderColor, width: 1.0)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x10382E4B),
                    blurRadius: 10,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: NavigationBarTheme(
                  data: NavigationBarThemeData(
                    indicatorColor: AppColors.selectedSurfaceLight,
                    labelTextStyle: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return AppTypography.caption(
                          fontSize: 13,
                          color: primaryColor,
                          fontWeight: FontWeight.bold,
                        );
                      }
                      return AppTypography.caption(
                        fontSize: 13,
                        color: secondaryTextColor,
                        fontWeight: FontWeight.w500,
                      );
                    }),
                  ),
                  child: NavigationBar(
                    height: 68,
                    backgroundColor: Colors.transparent,
                    selectedIndex: _currentIndex.clamp(0, 4),
                    onDestinationSelected: (index) {
                      setState(() => _currentIndex = index);
                    },
                    destinations: [
                      NavigationDestination(
                        icon: Icon(
                          Icons.wb_sunny_outlined,
                          size: 24,
                          color: secondaryTextColor,
                        ),
                        selectedIcon: Icon(
                          Icons.wb_sunny_rounded,
                          size: 24,
                          color: primaryColor,
                        ),
                        label: 'Today',
                      ),
                      NavigationDestination(
                        icon: Icon(
                          Icons.calendar_month_outlined,
                          size: 24,
                          color: secondaryTextColor,
                        ),
                        selectedIcon: Icon(
                          Icons.calendar_month_rounded,
                          size: 24,
                          color: primaryColor,
                        ),
                        label: 'My Plan',
                      ),
                      NavigationDestination(
                        icon: Icon(
                          Icons.insights_outlined,
                          size: 24,
                          color: secondaryTextColor,
                        ),
                        selectedIcon: Icon(
                          Icons.insights_rounded,
                          size: 24,
                          color: primaryColor,
                        ),
                        label: 'Progress',
                      ),
                      NavigationDestination(
                        icon: Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 24,
                          color: secondaryTextColor,
                        ),
                        selectedIcon: Icon(
                          Icons.chat_bubble_rounded,
                          size: 24,
                          color: primaryColor,
                        ),
                        label: 'Get Help',
                      ),
                      NavigationDestination(
                        icon: Icon(
                          Icons.assignment_outlined,
                          size: 24,
                          color: secondaryTextColor,
                        ),
                        selectedIcon: Icon(
                          Icons.assignment_rounded,
                          size: 24,
                          color: primaryColor,
                        ),
                        label: 'My Details',
                      ),
                    ],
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
      child: Container(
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

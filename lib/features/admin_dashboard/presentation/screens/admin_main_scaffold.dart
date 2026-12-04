import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../auth/models/user_model.dart';
import '../../../diet_plans/controllers/diet_plan_controller.dart';
import '../../../diet_plans/presentation/screens/admin_food_library_screen.dart';
import '../../../diet_plans/presentation/screens/admin_meal_plan_builder_screen.dart';
import '../../../diet_plans/presentation/widgets/admin_document_upload_sheet.dart';
import '../../../help_requests/controllers/help_request_controller.dart';
import '../../../help_requests/presentation/screens/admin_requests_screen.dart';
import '../../../questionnaires/controllers/questionnaire_controller.dart';
import '../widgets/admin_command_search_modal.dart';
import 'admin_overview_screen.dart';
import 'admin_users_screen.dart';

class AdminMainScaffold extends ConsumerStatefulWidget {
  final int initialIndex;

  const AdminMainScaffold({super.key, this.initialIndex = 0});

  @override
  ConsumerState<AdminMainScaffold> createState() => _AdminMainScaffoldState();
}

class _AdminMainScaffoldState extends ConsumerState<AdminMainScaffold> {
  late int _selectedIndex;

  final List<Widget> _pages = const [
    AdminOverviewScreen(),
    AdminUsersScreen(),
    AdminFoodLibraryScreen(),
    AdminMealPlanBuilderScreen(),
    AdminRequestsScreen(),
  ];

  final List<Map<String, dynamic>> _navItems = const [
    {
      'label': 'Overview',
      'icon': Icons.dashboard_outlined,
      'selectedIcon': Icons.dashboard_rounded,
    },
    {
      'label': 'Users',
      'icon': Icons.people_outline,
      'selectedIcon': Icons.people_rounded,
    },
    {
      'label': 'Food Library',
      'icon': Icons.restaurant_menu_outlined,
      'selectedIcon': Icons.restaurant_menu_rounded,
    },
    {
      'label': 'Plan Builder',
      'icon': Icons.edit_calendar_outlined,
      'selectedIcon': Icons.edit_calendar_rounded,
    },
    {
      'label': 'Requests',
      'icon': Icons.chat_bubble_outline_rounded,
      'selectedIcon': Icons.chat_bubble_rounded,
    },
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    if (_selectedIndex >= _pages.length) _selectedIndex = 0;
  }

  void _showMobileMoreSheet(
    BuildContext context,
    int pendingCount,
    int openRequestsCount,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;

    showModalBottomSheet(
      context: context,
      backgroundColor: surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.restaurant_menu_rounded,
                    color: Color(0xFF10B981)),
                title: Text(
                  'Food & Recipe Library',
                  style:
                      TextStyle(color: textColor, fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                    '50+ clinical recipes and macro formulations'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _selectedIndex = 2);
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_calendar_rounded,
                    color: Color(0xFFEAB308)),
                title: Text(
                  'Plan Builder',
                  style:
                      TextStyle(color: textColor, fontWeight: FontWeight.bold),
                ),
                subtitle: const Text('Circadian meal plans & schedules'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _selectedIndex = 3);
                },
              ),
              ListTile(
                leading: Badge.count(
                  count: openRequestsCount,
                  isLabelVisible: openRequestsCount > 0,
                  backgroundColor: AppColors.primary,
                  child: const Icon(Icons.chat_bubble_rounded,
                      color: Color(0xFF6366F1)),
                ),
                title: Text(
                  'Help Requests',
                  style:
                      TextStyle(color: textColor, fontWeight: FontWeight.bold),
                ),
                subtitle:
                    const Text('Patient communication and ticket triage'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _selectedIndex = 4);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserModelProvider).value;
    final isDesktop = MediaQuery.of(context).size.width >= 860;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final pendingSubmissionsAsync = ref.watch(pendingSubmissionsProvider);
    final pendingCount = pendingSubmissionsAsync.value?.length ?? 0;

    final allRequestsAsync = ref.watch(allRequestsProvider);
    final openRequestsCount =
        allRequestsAsync.value?.where((r) => r.status == 'open').length ?? 0;

    final primaryColor = isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryTextLight;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFDFBA63),
                  width: 1.5,
                ),
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/diet2dine_logo.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Text(
              'diet2dine',
              style: AppTypography.serifHeading(
                fontSize: 24,
                color: primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.selectedSurfaceDark
                    : AppColors.selectedSurfaceLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Dietitian Workspace',
                style: AppTypography.caption(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ),
          ],
        ),
        actions: [
          // Universal Quick Search & Command Bar
          InkWell(
            onTap: () => AdminCommandSearchModal.show(context),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.selectedSurfaceDark
                    : AppColors.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.search_rounded, size: 16, color: primaryColor),
                  const SizedBox(width: 8),
                  Text(
                    isDesktop
                        ? 'Quick Search Patients & Plans (Ctrl+K)'
                        : 'Search...',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: secondaryTextColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark
                  ? AppColors.selectedSurfaceDark
                  : AppColors.peachSurface,
              foregroundColor: primaryColor,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.upload_file_rounded, size: 16),
            label: const Text(
              'Upload Document',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            onPressed: () {
              AdminDocumentUploadSheet.show(
                context,
                onPlanParsedAndApproved: (plan) async {
                  final patients = ref.read(allPatientsProvider).value ?? [];
                  UserModel? patient;
                  if (patients.isNotEmpty) {
                    patient = patients.firstWhere(
                      (p) => p.displayName.toLowerCase().contains(plan.patientName.toLowerCase()),
                      orElse: () => patients.first,
                    );
                  }
                  if (patient != null) {
                    final adminUser = ref.read(currentUserModelProvider).value;
                    await ref.read(dietPlanRepositoryProvider).saveAndActivateClinicalPlan(
                          userId: patient.uid,
                          planTitle: plan.planTitle,
                          meals: plan.meals,
                          notes: plan.clinicalGuidelines,
                          adminId: adminUser?.displayName ?? 'Dr. Ananya Sharma, RD',
                        );
                  }
                  if (context.mounted) {
                    final targetUid = patient?.uid ?? '7SeXe3jk5Qhrys5HzwyoviiBtzT2';
                    context.push(
                      '/care/users/$targetUid/plan?name=${Uri.encodeComponent(plan.patientName)}',
                    );
                  }
                },
              );
            },
          ),
          const SizedBox(width: 6),
          if (user != null && isDesktop)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: Center(
                child: Text(
                  user.displayName,
                  style: AppTypography.caption(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ),
            ),
          if (isDesktop)
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: primaryColor,
                backgroundColor: isDark
                    ? AppColors.selectedSurfaceDark
                    : AppColors.selectedSurfaceLight,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.smartphone_rounded, size: 16),
              label: const Text('Patient App'),
              onPressed: () => context.push('/today'),
            )
          else
            IconButton(
              icon: const Icon(Icons.smartphone_rounded),
              tooltip: 'Switch to Patient App',
              onPressed: () => context.push('/today'),
            ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sign Out',
            onPressed: () {
              ref.read(authControllerProvider.notifier).signOut();
              context.go('/login');
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Row(
        children: [
          // Navigation rail on desktop / tablet
          if (isDesktop)
            NavigationRail(
              backgroundColor: surfaceColor,
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) =>
                  setState(() => _selectedIndex = index),
              labelType: NavigationRailLabelType.all,
              indicatorColor: isDark
                  ? AppColors.selectedSurfaceDark
                  : AppColors.selectedSurfaceLight,
              selectedLabelTextStyle: AppTypography.caption(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
              unselectedLabelTextStyle: AppTypography.caption(
                fontSize: 13,
                color: secondaryTextColor,
              ),
              destinations: _navItems.map((item) {
                final label = item['label'] as String;
                int badgeCount = 0;
                if (label == 'Requests') badgeCount = openRequestsCount;

                Widget iconWidget = Icon(
                  item['icon'] as IconData,
                  color: secondaryTextColor,
                );
                Widget selectedIconWidget = Icon(
                  item['selectedIcon'] as IconData,
                  color: primaryColor,
                );

                if (badgeCount > 0) {
                  iconWidget = Badge.count(
                    count: badgeCount,
                    backgroundColor: AppColors.primary,
                    textColor: Colors.white,
                    child: iconWidget,
                  );
                  selectedIconWidget = Badge.count(
                    count: badgeCount,
                    backgroundColor: AppColors.primary,
                    textColor: Colors.white,
                    child: selectedIconWidget,
                  );
                }

                return NavigationRailDestination(
                  icon: iconWidget,
                  selectedIcon: selectedIconWidget,
                  label: Text(label),
                );
              }).toList(),
            ),
          if (isDesktop)
            VerticalDivider(thickness: 1, width: 1, color: borderColor),

          // Main area
          Expanded(child: _pages[_selectedIndex]),
        ],
      ),
      bottomNavigationBar: isDesktop
          ? null
          : Container(
              decoration: BoxDecoration(
                color: surfaceColor,
                border: Border(top: BorderSide(color: borderColor, width: 1.0)),
              ),
              child: SafeArea(
                child: NavigationBarTheme(
                  data: NavigationBarThemeData(
                    indicatorColor: isDark
                        ? AppColors.selectedSurfaceDark
                        : AppColors.selectedSurfaceLight,
                    labelTextStyle: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return AppTypography.caption(
                          fontSize: 11,
                          color: primaryColor,
                          fontWeight: FontWeight.bold,
                        );
                      }
                      return AppTypography.caption(
                        fontSize: 11,
                        color: secondaryTextColor,
                        fontWeight: FontWeight.w500,
                      );
                    }),
                  ),
                  child: Builder(
                    builder: (context) {
                      final screenWidth = MediaQuery.of(context).size.width;
                      final isCompact = screenWidth < 720;

                      if (isCompact) {
                        int compactIndex;
                        if (_selectedIndex == 0) {
                          compactIndex = 0;
                        } else if (_selectedIndex == 1) {
                          compactIndex = 1;
                        } else if (_selectedIndex == 5) {
                          compactIndex = 2;
                        } else if (_selectedIndex == 3) {
                          compactIndex = 3;
                        } else {
                          compactIndex = 4;
                        }

                        final totalMoreBadges = pendingCount + openRequestsCount;

                        return NavigationBar(
                          height: 64,
                          backgroundColor: Colors.transparent,
                          selectedIndex: compactIndex,
                          onDestinationSelected: (idx) {
                            if (idx == 0) {
                              setState(() => _selectedIndex = 0);
                            } else if (idx == 1) {
                              setState(() => _selectedIndex = 1);
                            } else if (idx == 2) {
                              setState(() => _selectedIndex = 5);
                            } else if (idx == 3) {
                              setState(() => _selectedIndex = 3);
                            } else if (idx == 4) {
                              _showMobileMoreSheet(
                                context,
                                pendingCount,
                                openRequestsCount,
                              );
                            }
                          },
                          destinations: [
                            const NavigationDestination(
                              icon: Icon(Icons.dashboard_outlined, size: 22),
                              selectedIcon: Icon(Icons.dashboard_rounded, size: 22),
                              label: 'Overview',
                            ),
                            const NavigationDestination(
                              icon: Icon(Icons.people_outline, size: 22),
                              selectedIcon: Icon(Icons.people_rounded, size: 22),
                              label: 'Patients',
                            ),
                            const NavigationDestination(
                              icon: Icon(Icons.edit_calendar_outlined, size: 22),
                              selectedIcon: Icon(Icons.edit_calendar_rounded, size: 22),
                              label: 'Plans',
                            ),
                            const NavigationDestination(
                              icon: Icon(Icons.manage_history_outlined, size: 22),
                              selectedIcon: Icon(Icons.manage_history_rounded, size: 22),
                              label: 'Logs',
                            ),
                            NavigationDestination(
                              icon: totalMoreBadges > 0
                                  ? Badge.count(
                                      count: totalMoreBadges,
                                      backgroundColor: AppColors.primary,
                                      textColor: Colors.white,
                                      child: const Icon(Icons.more_horiz_rounded, size: 22),
                                    )
                                  : const Icon(Icons.more_horiz_rounded, size: 22),
                              selectedIcon: const Icon(Icons.more_horiz_rounded, size: 22),
                              label: 'More',
                            ),
                          ],
                        );
                      }

                      return NavigationBar(
                        height: 64,
                        backgroundColor: Colors.transparent,
                        selectedIndex: _selectedIndex,
                        onDestinationSelected: (index) =>
                            setState(() => _selectedIndex = index),
                        destinations: _navItems.map((item) {
                          final label = item['label'] as String;
                          int badgeCount = 0;
                          if (label == 'Requests') badgeCount = openRequestsCount;

                          Widget iconWidget = Icon(
                            item['icon'] as IconData,
                            size: 22,
                            color: secondaryTextColor,
                          );
                          Widget selectedIconWidget = Icon(
                            item['selectedIcon'] as IconData,
                            size: 22,
                            color: primaryColor,
                          );

                          if (badgeCount > 0) {
                            iconWidget = Badge.count(
                              count: badgeCount,
                              backgroundColor: AppColors.primary,
                              textColor: Colors.white,
                              child: iconWidget,
                            );
                            selectedIconWidget = Badge.count(
                              count: badgeCount,
                              backgroundColor: AppColors.primary,
                              textColor: Colors.white,
                              child: selectedIconWidget,
                            );
                          }

                          return NavigationDestination(
                            icon: iconWidget,
                            selectedIcon: selectedIconWidget,
                            label: label,
                          );
                        }).toList(),
                      );
                    },
                  ),
                ),
              ),
            ),
    );
  }
}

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
import 'admin_dietitians_screen.dart';
import 'admin_overview_screen.dart';
import 'admin_reports_billing_screen.dart';
import 'admin_users_screen.dart';

class AdminMainScaffold extends ConsumerStatefulWidget {
  final int initialIndex;
  final String? initialSection;

  const AdminMainScaffold({
    super.key,
    this.initialIndex = 0,
    this.initialSection,
  });

  @override
  ConsumerState<AdminMainScaffold> createState() => _AdminMainScaffoldState();
}

class _AdminMainScaffoldState extends ConsumerState<AdminMainScaffold> {
  late int _selectedIndex;
  String? _pendingSection;

  List<Widget> _pagesForRole(bool isSuperAdmin) => [
        const AdminOverviewScreen(),
        const AdminUsersScreen(),
        if (isSuperAdmin) const AdminDietitiansScreen(),
        const AdminFoodLibraryScreen(),
        const AdminMealPlanBuilderScreen(),
        const AdminRequestsScreen(),
        const AdminReportsBillingScreen(),
      ];

  List<Map<String, dynamic>> _navItemsForRole(bool isSuperAdmin) => [
        {
          'id': 'overview',
          'label': 'Overview',
          'icon': Icons.dashboard_outlined,
          'selectedIcon': Icons.dashboard_rounded,
        },
        {
          'id': 'users',
          'label': 'Users',
          'icon': Icons.people_outline,
          'selectedIcon': Icons.people_rounded,
        },
        if (isSuperAdmin)
          {
            'id': 'dietitians',
            'label': 'Dietitians',
            'icon': Icons.medical_services_outlined,
            'selectedIcon': Icons.medical_services_rounded,
          },
        {
          'id': 'foods',
          'label': 'Food Library',
          'icon': Icons.restaurant_menu_outlined,
          'selectedIcon': Icons.restaurant_menu_rounded,
        },
        {
          'id': 'plan-builder',
          'label': 'Plan Builder',
          'icon': Icons.edit_calendar_outlined,
          'selectedIcon': Icons.edit_calendar_rounded,
        },
        {
          'id': 'requests',
          'label': 'Requests',
          'icon': Icons.chat_bubble_outline_rounded,
          'selectedIcon': Icons.chat_bubble_rounded,
        },
        {
          'id': 'reports-billing',
          'label': 'Reports & Billing',
          'icon': Icons.receipt_long_outlined,
          'selectedIcon': Icons.receipt_long_rounded,
        },
      ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    _pendingSection = widget.initialSection;
  }

  int _resolveIndexForSection(
      String sectionId, List<Map<String, dynamic>> navItems) {
    final idx = navItems.indexWhere((item) => item['id'] == sectionId);
    return idx >= 0 ? idx : 0;
  }

  void _showMobileMoreSheet(
    BuildContext context,
    int pendingCount,
    int openRequestsCount,
    List<Map<String, dynamic>> navItems,
  ) {
    const surfaceColor = AppColors.surfaceLight;
    const textColor = AppColors.textLight;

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
              ...navItems.asMap().entries.map((entry) {
                final item = entry.value;
                return ListTile(
                  leading: Icon(
                    item['selectedIcon'] as IconData,
                    color: AppColors.primaryLight,
                  ),
                  title: Text(
                    item['label'] as String,
                    style: const TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _pendingSection = null;
                      _selectedIndex = entry.key;
                    });
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserModelProvider).value;
    final isSuperAdmin = user?.isSuperAdmin == true;
    final pages = _pagesForRole(isSuperAdmin);
    final navItems = _navItemsForRole(isSuperAdmin);

    if (_pendingSection != null) {
      _selectedIndex = _resolveIndexForSection(_pendingSection!, navItems);
      _pendingSection = null;
    }
    final activeIndex = _selectedIndex.clamp(0, pages.length - 1);

    final isDesktop = MediaQuery.of(context).size.width >= 860;

    final pendingSubmissionsAsync = ref.watch(pendingSubmissionsProvider);
    final pendingCount = pendingSubmissionsAsync.value?.length ?? 0;

    final allRequestsAsync = ref.watch(allRequestsProvider);
    final openRequestsCount =
        allRequestsAsync.value?.where((r) => r.status == 'open').length ?? 0;

    const primaryColor = AppColors.primaryLight;
    const surfaceColor = AppColors.surfaceLight;
    const borderColor = AppColors.borderLight;
    const textColor = AppColors.textLight;
    const secondaryTextColor = AppColors.secondaryTextLight;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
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
                  color: primaryColor,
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.selectedSurfaceLight,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: borderColor),
              ),
              child: Text(
                user?.isSuperAdmin == true
                    ? 'Super Admin Portal'
                    : 'Dietitian Workspace',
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
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(999),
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
              backgroundColor: AppColors.peachSurface,
              foregroundColor: primaryColor,
              elevation: 0,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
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
                          adminId: adminUser?.uid ?? '',
                        );
                    if (context.mounted) {
                      context.push(
                        '/care/users/${patient.uid}/plan?name=${Uri.encodeComponent(plan.patientName)}',
                      );
                    }
                  } else if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Select or assign a patient before attaching an uploaded plan.',
                        ),
                      ),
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
                backgroundColor: AppColors.selectedSurfaceLight,
                minimumSize: const Size(0, 40),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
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
              selectedIndex: activeIndex,
              onDestinationSelected: (index) =>
                  setState(() => _selectedIndex = index),
              labelType: NavigationRailLabelType.all,
              indicatorColor: AppColors.selectedSurfaceLight,
              selectedLabelTextStyle: AppTypography.caption(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
              unselectedLabelTextStyle: AppTypography.caption(
                fontSize: 13,
                color: secondaryTextColor,
              ),
              destinations: navItems.map((item) {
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
          Expanded(child: pages[activeIndex]),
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
                    indicatorColor: AppColors.selectedSurfaceLight,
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
                        final planIdx =
                            _resolveIndexForSection('plan-builder', navItems);
                        final reqIdx =
                            _resolveIndexForSection('requests', navItems);
                        int compactIndex;
                        if (activeIndex == 0) {
                          compactIndex = 0;
                        } else if (activeIndex == 1) {
                          compactIndex = 1;
                        } else if (activeIndex == planIdx) {
                          compactIndex = 2;
                        } else if (activeIndex == reqIdx) {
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
                              setState(() => _selectedIndex = planIdx);
                            } else if (idx == 3) {
                              setState(() => _selectedIndex = reqIdx);
                            } else if (idx == 4) {
                              _showMobileMoreSheet(
                                context,
                                pendingCount,
                                openRequestsCount,
                                navItems,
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
                            NavigationDestination(
                              icon: openRequestsCount > 0
                                  ? Badge.count(
                                      count: openRequestsCount,
                                      backgroundColor: AppColors.primary,
                                      textColor: Colors.white,
                                      child: const Icon(Icons.chat_bubble_outline_rounded, size: 22),
                                    )
                                  : const Icon(Icons.chat_bubble_outline_rounded, size: 22),
                              selectedIcon: const Icon(Icons.chat_bubble_rounded, size: 22),
                              label: 'Requests',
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
                        selectedIndex: activeIndex,
                        onDestinationSelected: (index) =>
                            setState(() => _selectedIndex = index),
                        destinations: navItems.map((item) {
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

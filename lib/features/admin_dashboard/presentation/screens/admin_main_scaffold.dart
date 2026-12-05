import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/accessibility/accessibility_providers.dart';
import '../../../../core/theme/admin_colors.dart';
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
import 'admin_patient_audit_logs_screen.dart';
import 'admin_reports_billing_screen.dart';
import 'admin_settings_screen.dart';
import 'admin_users_screen.dart';

class AdminMainScaffold extends ConsumerStatefulWidget {
  final int initialIndex;
  final String? initialSection;
  final String? initialPatientId;
  final String? initialPatientName;

  const AdminMainScaffold({
    super.key,
    this.initialIndex = 0,
    this.initialSection,
    this.initialPatientId,
    this.initialPatientName,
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
        AdminPatientAuditLogsScreen(initialUserId: widget.initialPatientId),
        const AdminFoodLibraryScreen(),
        AdminMealPlanBuilderScreen(
          initialUserId: widget.initialPatientId,
          initialUserName: widget.initialPatientName,
        ),
        const AdminRequestsScreen(),
        const AdminReportsBillingScreen(),
        const AdminSettingsScreen(),
      ];

  List<Map<String, dynamic>> _navItemsForRole(bool isSuperAdmin) => [
        {
          'id': 'overview',
          'label': 'Overview',
          'section': 'Workspace',
          'icon': Icons.dashboard_outlined,
          'selectedIcon': Icons.dashboard_rounded,
        },
        {
          'id': 'users',
          'label': 'Users',
          'section': 'Workspace',
          'icon': Icons.people_outline,
          'selectedIcon': Icons.people_rounded,
        },
        if (isSuperAdmin)
          {
            'id': 'dietitians',
            'label': 'Dietitians',
            'section': 'Workspace',
            'icon': Icons.medical_services_outlined,
            'selectedIcon': Icons.medical_services_rounded,
          },
        {
          'id': 'daily-tracking',
          'label': 'Daily Tracking',
          'section': 'Monitoring',
          'icon': Icons.fact_check_outlined,
          'selectedIcon': Icons.fact_check_rounded,
        },
        {
          'id': 'foods',
          'label': 'Food Library',
          'section': 'Nutrition',
          'icon': Icons.restaurant_menu_outlined,
          'selectedIcon': Icons.restaurant_menu_rounded,
        },
        {
          'id': 'plan-builder',
          'label': 'Plan Builder',
          'section': 'Nutrition',
          'icon': Icons.edit_calendar_outlined,
          'selectedIcon': Icons.edit_calendar_rounded,
        },
        {
          'id': 'requests',
          'label': 'Requests',
          'section': 'Care & Intake',
          'icon': Icons.chat_bubble_outline_rounded,
          'selectedIcon': Icons.chat_bubble_rounded,
        },
        {
          'id': 'reports-billing',
          'label': 'Reports & Billing',
          'section': 'Administration',
          'icon': Icons.receipt_long_outlined,
          'selectedIcon': Icons.receipt_long_rounded,
        },
        {
          'id': 'settings',
          'label': 'Settings',
          'section': 'Administration',
          'icon': Icons.settings_outlined,
          'selectedIcon': Icons.settings_rounded,
        },
      ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    _pendingSection = widget.initialSection;
  }

  @override
  void didUpdateWidget(covariant AdminMainScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSection != widget.initialSection &&
        widget.initialSection != null) {
      _pendingSection = widget.initialSection;
    } else if (oldWidget.initialIndex != widget.initialIndex) {
      _selectedIndex = widget.initialIndex;
    }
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
    const surfaceColor = AdminColors.surfaceLight;
    const textColor = AdminColors.textLight;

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
                    color: AdminColors.primaryLight,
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

  void _openDocumentUploadSheet() {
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
          if (mounted) {
            context.push(
              '/care/users/${patient.uid}/plan?name=${Uri.encodeComponent(plan.patientName)}',
            );
          }
        } else if (mounted) {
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

    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 860;
    final isWideHeader = screenWidth >= 1040;
    final motionEnabled = ref.watch(accessibilityProvider).motionEnabled;

    final pendingSubmissionsAsync = ref.watch(pendingSubmissionsProvider);
    final pendingCount = pendingSubmissionsAsync.value?.length ?? 0;

    final allRequestsAsync = ref.watch(allRequestsProvider);
    final openRequestsCount =
        allRequestsAsync.value?.where((r) => r.status == 'open').length ?? 0;

    const primaryColor = AdminColors.primaryLight;
    const surfaceColor = AdminColors.surfaceLight;
    const borderColor = AdminColors.borderLight;
    const textColor = AdminColors.textLight;
    const secondaryTextColor = AdminColors.secondaryTextLight;

    return Scaffold(
      backgroundColor: AdminColors.backgroundLight,
      appBar: AppBar(
        toolbarHeight: 60,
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
            Flexible(
              child: Text(
                'diet2dine',
                overflow: TextOverflow.ellipsis,
                style: AppTypography.serifHeading(
                  fontSize: 24,
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (isWideHeader) ...[
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: AdminColors.selectedSurfaceLight,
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
          ],
        ),
        actions: [
          // Universal Quick Search & Command Bar
          if (isWideHeader)
            InkWell(
              onTap: () => AdminCommandSearchModal.show(context),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AdminColors.background,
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
                          ? 'Search (Ctrl+K)'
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
            )
          else
            IconButton(
              icon: Icon(Icons.search_rounded, color: primaryColor),
              tooltip: 'Quick Search Patients & Plans',
              onPressed: () => AdminCommandSearchModal.show(context),
            ),
          const SizedBox(width: 4),
          if (isWideHeader)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminColors.peachSurface,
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
              onPressed: _openDocumentUploadSheet,
            )
          else
            IconButton(
              icon: Icon(Icons.upload_file_rounded, color: primaryColor),
              tooltip: 'Upload Document',
              onPressed: _openDocumentUploadSheet,
            ),
          const SizedBox(width: 6),
          if (user != null && screenWidth >= 1360)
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
                backgroundColor: AdminColors.selectedSurfaceLight,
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
                  // Compact 228px Sage & Botanical SaaS Sidebar on desktop / tablet
          if (isDesktop)
            Container(
              width: 228,
              color: surfaceColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 2),
                    child: Container(
                      height: 68,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AdminColors.border),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/images/admin_care_desk.jpg',
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: AdminColors.secondarySoft,
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.08),
                                  const Color(0xFF1B3325)
                                      .withValues(alpha: 0.72),
                                ],
                              ),
                            ),
                          ),
                          const Positioned(
                            left: 10,
                            bottom: 8,
                            right: 10,
                            child: Row(
                              children: [
                                Icon(Icons.eco_rounded,
                                    color: Colors.white, size: 13),
                                SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    'Botanical Care Studio',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 12,
                      ),
                      itemCount: navItems.length,
                      itemBuilder: (context, index) {
                        final item = navItems[index];
                        final label = item['label'] as String;
                        final section = item['section'] as String? ?? '';
                        final prevSection = index > 0
                            ? (navItems[index - 1]['section'] as String? ?? '')
                            : '';
                        final isSelected = index == activeIndex;
                        int badgeCount = 0;
                        if (label == 'Requests') {
                          badgeCount = openRequestsCount + pendingCount;
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (section.isNotEmpty && section != prevSection)
                              Padding(
                                padding: EdgeInsets.only(
                                  left: 10,
                                  right: 10,
                                  top: index == 0 ? 2 : 12,
                                  bottom: 4,
                                ),
                                child: Text(
                                  section.toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.9,
                                    color: AdminColors.secondaryText,
                                  ),
                                ),
                              ),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(11),
                                  hoverColor: AdminColors.secondarySoft
                                      .withValues(alpha: 0.55),
                                  onTap: () =>
                                      setState(() => _selectedIndex = index),
                                  child: AnimatedContainer(
                                    duration: motionEnabled
                                        ? const Duration(milliseconds: 180)
                                        : Duration.zero,
                                    curve: Curves.easeOutCubic,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AdminColors.secondary
                                              .withValues(alpha: 0.72)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(11),
                                      border: Border.all(
                                        color: isSelected
                                            ? AdminColors.primary
                                                .withValues(alpha: 0.35)
                                            : Colors.transparent,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          (isSelected
                                                  ? item['selectedIcon']
                                                  : item['icon'])
                                              as IconData,
                                          size: 18,
                                          color: isSelected
                                              ? AdminColors.primaryHover
                                              : secondaryTextColor,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: isSelected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: isSelected
                                                  ? AdminColors.text
                                                  : secondaryTextColor,
                                            ),
                                          ),
                                        ),
                                        if (badgeCount > 0)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AdminColors.primary,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              '$badgeCount',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const Divider(height: 1, color: AdminColors.border),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AdminColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AdminColors.border),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 15,
                            backgroundColor: AdminColors.secondary,
                            child: Text(
                              (user?.displayName ?? 'A')
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AdminColors.primaryHover,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  user?.displayName ?? 'Clinic Staff',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AdminColors.text,
                                  ),
                                ),
                                Text(
                                  isSuperAdmin ? 'Super Admin' : 'Dietitian',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: AdminColors.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (isDesktop)
            VerticalDivider(thickness: 1, width: 1, color: borderColor),

          // Main 100% browser width area with smooth page transitions
          Expanded(
            child: AnimatedSwitcher(
              duration: motionEnabled
                  ? const Duration(milliseconds: 200)
                  : Duration.zero,
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: KeyedSubtree(
                key: ValueKey('admin_page_$activeIndex'),
                child: pages[activeIndex],
              ),
            ),
          ),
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
                    indicatorColor: AdminColors.selectedSurfaceLight,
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
                                      backgroundColor: AdminColors.primary,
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
                                      backgroundColor: AdminColors.primary,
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
                              backgroundColor: AdminColors.primary,
                              textColor: Colors.white,
                              child: iconWidget,
                            );
                            selectedIconWidget = Badge.count(
                              count: badgeCount,
                              backgroundColor: AdminColors.primary,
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

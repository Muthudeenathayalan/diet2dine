import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:diet2dine/core/accessibility/accessibility_providers.dart';
import 'package:diet2dine/core/theme/admin_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/help_requests/controllers/help_request_controller.dart';
import 'package:diet2dine/features/help_requests/models/help_request_model.dart';
import 'package:diet2dine/features/questionnaires/controllers/questionnaire_controller.dart';
import '../../models/dietitian_model.dart';
import '../../repositories/admin_portal_repository.dart';
import '../widgets/admin_patient_quick_drawer.dart';

/// Real-time Healthcare SaaS Overview Dashboard for Super Admins & Dietitians.
/// 100% derived from live Firebase data (zero fabricated numbers or demo feeds).
class AdminOverviewScreen extends ConsumerStatefulWidget {
  const AdminOverviewScreen({super.key});

  @override
  ConsumerState<AdminOverviewScreen> createState() =>
      _AdminOverviewScreenState();
}

class _AdminOverviewScreenState extends ConsumerState<AdminOverviewScreen> {
  bool _showMonthlyAnalytics = false;

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentUserModelProvider).value;
    final allPatientsAsync = ref.watch(allPatientsProvider);
    final dietitiansAsync = ref.watch(allDietitiansProvider);
    final publishedPlansAsync = ref.watch(scopedPublishedPlansProvider);
    final recentLogsAsync = ref.watch(scopedRecentDailyLogsProvider);
    final consultationsAsync = ref.watch(scopedConsultationsProvider);
    final pendingSubmissionsAsync = ref.watch(pendingSubmissionsProvider);
    final allRequestsAsync = ref.watch(allRequestsProvider);

    final patients = allPatientsAsync.value ?? [];
    final dietitians = dietitiansAsync.value ?? [];
    final publishedPlans = publishedPlansAsync.value ?? [];
    final recentLogs = recentLogsAsync.value ?? [];
    final consultations = consultationsAsync.value ?? [];
    final pendingSubmissions = pendingSubmissionsAsync.value ?? [];
    final allRequests = allRequestsAsync.value ?? [];

    final totalUsers = patients.length;
    final activeUsers =
        patients.where((p) => p.status == 'active' || p.hasActivePlan).length;
    final totalDietitians = dietitians.length;
    final activeDietPlans = publishedPlans.length;
    final pendingConsultations =
        consultations.where((c) => c.status == 'Pending').length;
    final pendingSubUids =
        pendingSubmissions.map((s) => s.userId).toSet();
    final extraPendingIntakes = patients
        .where(
          (p) =>
              !pendingSubUids.contains(p.uid) &&
              (p.hasPendingApproval ||
                  (!p.hasActivePlan && p.status == 'submitted')),
        )
        .length;
    final pendingIntakeCount = pendingSubUids.length + extraPendingIntakes;
    final openRequestsCount =
        allRequests.where((r) => r.status == 'open').length;

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final todayLogs = recentLogs.where((l) => l.date == todayStr).toList();
    final todayLogsByUser = {for (final l in todayLogs) l.userId: l};
    final todayMealsLogged = todayLogs.fold<int>(
      0,
      (sum, log) => sum + log.completedMealCount,
    );
    final activePlanPatients = patients.where((p) => p.hasActivePlan).toList();
    int expectedTodayMeals = 0;
    for (final p in activePlanPatients) {
      final log = todayLogsByUser[p.uid];
      expectedTodayMeals +=
          (log != null && log.totalMealCount > 0) ? log.totalMealCount : 3;
    }
    for (final log in todayLogs) {
      if (!activePlanPatients.any((p) => p.uid == log.userId)) {
        expectedTodayMeals += log.totalMealCount > 0 ? log.totalMealCount : 3;
      }
    }
    final todayCompliancePct = expectedTodayMeals > 0
        ? ((todayMealsLogged / expectedTodayMeals) * 100).round().clamp(0, 100)
        : 0;

    final todayFormatted =
        DateFormat('EEEE, MMM d, yyyy').format(DateTime.now());

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Editorial Hero Banner with Custom Artwork
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AdminColors.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AdminColors.border),
                  boxShadow: AdminColors.cardShadow,
                ),
                child: LayoutBuilder(
                  builder: (context, heroConstraints) {
                    final showHeroImage = heroConstraints.maxWidth >= 680;
                    return Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AdminColors.peachSurface,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${currentUser?.roleLabel ?? "Clinical Staff"} • $todayFormatted',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AdminColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                currentUser?.isSuperAdmin == true
                                    ? 'Clinical Operations Overview'
                                    : 'Nutritionist Care Overview',
                                style: AppTypography.serifHeading(
                                  fontSize: 30,
                                  color: AdminColors.textLight,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Welcome back, ${currentUser?.displayName ?? "Clinician"}. Track real-time patient meal compliance, identify who needs follow-up, and publish clinical diet charts.',
                                style: AppTypography.bodyText(
                                  fontSize: 14.5,
                                  color: AdminColors.secondaryTextLight,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 10,
                                runSpacing: 8,
                                children: [
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AdminColors.primary,
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(0, 44),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 18,
                                        vertical: 11,
                                      ),
                                      shape: const StadiumBorder(),
                                    ),
                                    onPressed: () => context.push('/care/users'),
                                    icon: const Icon(Icons.people_alt_rounded, size: 18),
                                    label: const Text('Review Patient Roster'),
                                  ),
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AdminColors.primary,
                                      side: const BorderSide(color: AdminColors.border),
                                      minimumSize: const Size(0, 44),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 18,
                                        vertical: 11,
                                      ),
                                      shape: const StadiumBorder(),
                                    ),
                                    onPressed: () =>
                                        context.push('/care/plan-builder'),
                                    icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                                    label: const Text('Build Diet Plan'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (showHeroImage) ...[
                          const SizedBox(width: 24),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.asset(
                              'assets/images/admin_plan_studio.jpg',
                              width: 268,
                              height: 164,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Image.asset(
                                'assets/images/admin_hero_nutrition.jpg',
                                width: 268,
                                height: 164,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),

              // 8 Operational KPI Cards (100% Real Data)
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 960
                      ? 4
                      : (constraints.maxWidth >= 600 ? 2 : 1);
                  final spacing = 12.0;
                  final itemWidth =
                      (constraints.maxWidth - (spacing * (cols - 1))) / cols;

                  final cards = [
                    _buildMetricCard(
                      title: 'Total Patients',
                      count: '$totalUsers',
                      subtitle: currentUser?.isSuperAdmin == true
                          ? 'Registered platform patients'
                          : 'Assigned to your care roster',
                      icon: Icons.people_alt_rounded,
                      accentColor: AdminColors.primaryLight,
                      onTap: () => context.push('/care/users'),
                    ),
                    _buildMetricCard(
                      title: 'Active Users',
                      count: '$activeUsers',
                      subtitle: '$activeDietPlans active diet plans',
                      icon: Icons.verified_user_rounded,
                      accentColor: AdminColors.success,
                      onTap: () => context.push('/care/users'),
                    ),
                    if (currentUser?.isSuperAdmin == true)
                      _buildMetricCard(
                        title: 'Total Nutritionists',
                        count: '$totalDietitians',
                        subtitle: 'Clinical staff profiles',
                        icon: Icons.medical_services_rounded,
                        accentColor: AdminColors.info,
                        onTap: () => context.push('/care/dietitians'),
                      )
                    else
                      _buildMetricCard(
                        title: 'Patients Needing Plan',
                        count:
                            '${patients.where((p) => !p.hasActivePlan).length}',
                        subtitle: 'Awaiting published diet chart',
                        icon: Icons.pending_actions_rounded,
                        accentColor: AdminColors.amber,
                        highlight: patients.any((p) => !p.hasActivePlan),
                        onTap: () => context.push('/care/users'),
                      ),
                    _buildMetricCard(
                      title: 'Meal Activity Today',
                      count: '$todayMealsLogged',
                      subtitle: expectedTodayMeals > 0
                          ? '$todayCompliancePct% check-in rate today'
                          : 'Meals logged today',
                      icon: Icons.check_circle_rounded,
                      accentColor: AdminColors.success,
                      highlight: todayMealsLogged > 0,
                      onTap: () => context.push('/care/users'),
                    ),
                    _buildMetricCard(
                      title: 'Pending Consultations',
                      count: '$pendingConsultations',
                      subtitle: pendingConsultations == 0
                          ? 'No pending bookings'
                          : 'Awaiting slot confirmation',
                      icon: Icons.calendar_today_rounded,
                      accentColor: AdminColors.amber,
                      highlight: pendingConsultations > 0,
                      onTap: () => context.push('/care/requests'),
                    ),
                    _buildMetricCard(
                      title: 'Pending Intake Reviews',
                      count: '$pendingIntakeCount',
                      subtitle: pendingIntakeCount == 0
                          ? 'All submissions verified'
                          : 'Onboarding questionnaires waiting',
                      icon: Icons.assignment_turned_in_rounded,
                      accentColor: AdminColors.primaryLight,
                      highlight: pendingIntakeCount > 0,
                      onTap: () => context.push('/care/requests'),
                    ),
                    _buildMetricCard(
                      title: 'Active Diet Plans',
                      count: '$activeDietPlans',
                      subtitle: 'Published clinical schedules',
                      icon: Icons.menu_book_rounded,
                      accentColor: AdminColors.accentWarm,
                      onTap: () => context.push('/care/plan-builder'),
                    ),
                    _buildMetricCard(
                      title: 'Open Help Requests',
                      count: '$openRequestsCount',
                      subtitle: openRequestsCount == 0
                          ? 'Inbox clear'
                          : 'Queries needing reply',
                      icon: Icons.chat_bubble_rounded,
                      accentColor: AdminColors.error,
                      highlight: openRequestsCount > 0,
                      onTap: () => context.push('/care/requests'),
                    ),
                  ];

                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: cards
                        .map((c) => SizedBox(width: itemWidth, child: c))
                        .toList(),
                  );
                },
              ),
              const SizedBox(height: 24),

              // Weekly & Monthly Meal Tracking Analytics
              _buildAnalyticsCard(recentLogs, patients.length),
              const SizedBox(height: 24),

              // Priority Clinical Triage + Recent Registrations side-by-side on desktop
              LayoutBuilder(
                builder: (context, constraints) {
                  final triageWidget = _buildPriorityTriageCockpit(
                    context,
                    patients,
                    pendingIntakeCount,
                  );
                  final registrationsWidget =
                      _buildRecentRegistrationsCard(context, patients);

                  if (constraints.maxWidth >= 900) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: triageWidget),
                        const SizedBox(width: 16),
                        Expanded(flex: 2, child: registrationsWidget),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      triageWidget,
                      const SizedBox(height: 16),
                      registrationsWidget,
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),

              // Live Activity Feed (100% real data from daily_logs, consultations, help_requests)
              _buildRecentActivityFeed(
                context,
                patients: patients,
                recentLogs: recentLogs,
                consultations: consultations,
                requests: allRequests,
              ),
              const SizedBox(height: 24),

              // Patient Care Readiness & Action Breakdown (Placed at end)
              _buildCohortReadinessBar(context, patients, pendingIntakeCount),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCohortReadinessBar(
    BuildContext context,
    List<UserModel> patients,
    int pendingIntakeCount,
  ) {
    final total = patients.length;
    final activeCount = patients.where((p) => p.hasActivePlan).length;
    final pendingCount = pendingIntakeCount;
    final needsPlanCount = (total - activeCount).clamp(0, total);

    final activeRatio = total > 0 ? activeCount / total : 0.0;
    final needsPlanRatio = total > 0 ? needsPlanCount / total : 0.0;

    return NourishCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Patient Care Readiness & Action Breakdown',
                    style: AppTypography.serifHeading(fontSize: 20),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Visual snapshot showing where staff follow-up is needed across all patients.',
                    style: AppTypography.caption(fontSize: 13.5),
                  ),
                ],
              ),
              if (needsPlanCount > 0 || pendingCount > 0)
                TextButton.icon(
                  onPressed: () => context.push('/care/users'),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: const Text('Focus on Pending Patients'),
                ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 14,
              child: total == 0
                  ? Container(color: AdminColors.border)
                  : Row(
                      children: [
                        if (activeCount > 0)
                          Expanded(
                            flex: activeCount,
                            child: Container(color: const Color(0xFF15803D)),
                          ),
                        if (needsPlanCount > 0)
                          Expanded(
                            flex: needsPlanCount,
                            child: Container(color: AdminColors.primary),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              _readinessLegend(
                'Active Plan Published',
                '$activeCount (${(activeRatio * 100).round()}%)',
                const Color(0xFF15803D),
              ),
              _readinessLegend(
                'Needs Plan / Follow-up',
                '$needsPlanCount (${(needsPlanRatio * 100).round()}%)',
                AdminColors.primary,
              ),
              _readinessLegend(
                'Pending Intake Review',
                '$pendingCount',
                const Color(0xFFD97706),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _readinessLegend(String label, String value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AdminColors.secondaryTextLight,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: AdminColors.textLight,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnalyticsCard(
    List<DailyLogSummary> recentLogs,
    int totalPatients,
  ) {
    final daysWindow = _showMonthlyAnalytics ? 30 : 7;
    final now = DateTime.now();
    final buckets = <String, int>{};

    for (int i = daysWindow - 1; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      final key = DateFormat('yyyy-MM-dd').format(d);
      buckets[key] = 0;
    }

    for (final log in recentLogs) {
      if (buckets.containsKey(log.date)) {
        buckets[log.date] = (buckets[log.date] ?? 0) + log.completedMealCount;
      }
    }

    final totalLoggedInWindow =
        buckets.values.fold<int>(0, (sum, count) => sum + count);
    final activeDays = buckets.values.where((c) => c > 0).length;
    final maxBarVal = buckets.values.fold<int>(1, (m, c) => c > m ? c : m);

    return NourishCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _showMonthlyAnalytics
                        ? 'Monthly Meal Tracking Analytics (Last 30 Days)'
                        : 'Weekly Meal Tracking Analytics (Last 7 Days)',
                    style: AppTypography.serifHeading(fontSize: 20),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$totalLoggedInWindow meal check-ins across $activeDays active days ($totalPatients patients tracked)',
                    style: AppTypography.caption(fontSize: 13),
                  ),
                ],
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Weekly (7d)')),
                  ButtonSegment(value: true, label: Text('Monthly (30d)')),
                ],
                selected: {_showMonthlyAnalytics},
                onSelectionChanged: (val) {
                  setState(() => _showMonthlyAnalytics = val.first);
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: buckets.entries.map((entry) {
                final fraction = entry.value / maxBarVal;
                final dateParsed = DateTime.tryParse(entry.key);
                final shortLabel = dateParsed != null
                    ? (_showMonthlyAnalytics
                        ? DateFormat('d').format(dateParsed)
                        : DateFormat('E').format(dateParsed))
                    : '';
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: _showMonthlyAnalytics ? 1.5 : 5,
                    ),
                    child: Tooltip(
                      message: '${entry.key}: ${entry.value} meals logged',
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (!_showMonthlyAnalytics || entry.value > 0)
                            Text(
                              '${entry.value}',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AdminColors.secondaryTextLight,
                              ),
                            ),
                          const SizedBox(height: 4),
                          Flexible(
                            child: FractionallySizedBox(
                              heightFactor:
                                  entry.value == 0 ? 0.06 : fraction.clamp(0.12, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: entry.value == 0
                                      ? AdminColors.borderLight
                                      : AdminColors.primaryLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            shortLabel,
                            style: const TextStyle(
                              fontSize: 10,
                              color: AdminColors.secondaryTextLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentRegistrationsCard(
    BuildContext context,
    List<UserModel> patients,
  ) {
    final sorted = List<UserModel>.from(patients)
      ..sort(
        (a, b) => (b.createdAt ?? DateTime(2000))
            .compareTo(a.createdAt ?? DateTime(2000)),
      );
    final recent = sorted.take(5).toList();

    return NourishCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Recent Registrations',
                style: AppTypography.serifHeading(fontSize: 19),
              ),
              TextButton(
                onPressed: () => context.push('/care/users'),
                child: const Text('All Users'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'No patients registered yet.',
                  style: AppTypography.caption(fontSize: 13),
                ),
              ),
            )
          else
            ...recent.map((p) {
              final dateStr = p.createdAt != null
                  ? DateFormat('MMM d').format(p.createdAt!)
                  : 'New';
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  radius: 18,
                  backgroundColor: AdminColors.selectedSurfaceLight,
                  foregroundColor: AdminColors.primaryLight,
                  child: Text(
                    p.displayName.isNotEmpty
                        ? p.displayName[0].toUpperCase()
                        : 'P',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                title: Text(
                  p.displayName,
                  style: const TextStyle(
                      fontSize: 13.5, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  p.assignedAdminName != null
                      ? 'Assigned: ${p.assignedAdminName}'
                      : p.email,
                  style: const TextStyle(fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  dateStr,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AdminColors.secondaryTextLight,
                  ),
                ),
                onTap: () => context.push('/admin/user/${p.uid}'),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildRecentActivityFeed(
    BuildContext context, {
    required List<UserModel> patients,
    required List<DailyLogSummary> recentLogs,
    required List<ConsultationBooking> consultations,
    required List<HelpRequestModel> requests,
  }) {
    final nameByUid = {for (final p in patients) p.uid: p.displayName};
    final events = <Map<String, dynamic>>[];

    for (final log in recentLogs.take(6)) {
      final patientName = nameByUid[log.userId] ?? 'Patient';
      events.add({
        'time': log.updatedAt ?? DateTime.tryParse(log.date) ?? DateTime.now(),
        'title':
            '$patientName logged ${log.completedMealCount} meal(s) on ${log.date}',
        'icon': Icons.restaurant_rounded,
        'color': AdminColors.success,
        'route': '/admin/user/${log.userId}',
      });
    }

    for (final c in consultations.take(4)) {
      events.add({
        'time': c.createdAt,
        'title':
            '${c.patientName} requested consultation (${c.preferredDate} • ${c.status})',
        'icon': Icons.calendar_month_rounded,
        'color': AdminColors.amber,
        'route': '/care/requests',
      });
    }

    for (final r in requests.take(4)) {
      events.add({
        'time': r.createdAt ?? DateTime.now(),
        'title': '${r.userName}: ${r.subject} (${r.status})',
        'icon': Icons.chat_bubble_outline_rounded,
        'color': AdminColors.primaryLight,
        'route': '/care/requests',
      });
    }

    events.sort(
      (a, b) => (b['time'] as DateTime).compareTo(a['time'] as DateTime),
    );
    final topEvents = events.take(8).toList();

    return NourishCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history_toggle_off_rounded,
                      color: AdminColors.primaryLight, size: 20),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Recent Real-Time Clinical Activity',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => context.push('/care/users'),
                child: const Text('View Patient Roster'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (topEvents.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'No clinical meal check-ins, consultations, or help requests recorded yet.',
                  style: AppTypography.caption(fontSize: 13),
                ),
              ),
            )
          else
            ...topEvents.map((ev) {
              final color = ev['color'] as Color;
              final timeStr =
                  DateFormat('MMM d, h:mm a').format(ev['time'] as DateTime);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AdminColors.backgroundLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AdminColors.borderLight),
                ),
                child: InkWell(
                  onTap: () => context.push(ev['route'] as String),
                  child: Row(
                    children: [
                      Icon(ev['icon'] as IconData, color: color, size: 18),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          ev['title'] as String,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AdminColors.textLight,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        timeStr,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AdminColors.secondaryTextLight,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String count,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    bool highlight = false,
    VoidCallback? onTap,
  }) {
    final motionEnabled = ref.watch(accessibilityProvider).motionEnabled;
    final card = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: highlight
            ? accentColor.withValues(alpha: 0.07)
            : AdminColors.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlight
              ? accentColor.withValues(alpha: 0.35)
              : AdminColors.borderLight,
          width: 1.1,
        ),
        boxShadow: AdminColors.cardShadow,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AdminColors.secondaryTextLight,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: accentColor, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              count,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: accentColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: AdminColors.secondaryTextLight,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
    if (!motionEnabled) return card;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 6),
          child: child,
        ),
      ),
      child: card,
    );
  }

  Widget _buildPriorityTriageCockpit(
    BuildContext context,
    List<UserModel> patients,
    int pendingCount,
  ) {
    final allTriagePatients = patients
        .where((p) => !p.hasActivePlan || p.hasPendingApproval)
        .toList();
    final triagePatients = allTriagePatients.take(5).toList();

    return NourishCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Priority Clinical Triage',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: allTriagePatients.isEmpty
                      ? AdminColors.successLight
                      : AdminColors.amberLight,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  allTriagePatients.isEmpty
                      ? 'All Plans Active'
                      : '${allTriagePatients.length} Need Care Plan',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: allTriagePatients.isEmpty
                        ? AdminColors.success
                        : AdminColors.amber,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (triagePatients.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'All patients in your scope have active, approved care plans.',
                style: AppTypography.caption(fontSize: 13),
              ),
            )
          else
            ...triagePatients.map((p) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AdminColors.backgroundLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AdminColors.borderLight),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AdminColors.selectedSurfaceLight,
                      foregroundColor: AdminColors.primaryLight,
                      child: Text(
                        p.displayName.isNotEmpty
                            ? p.displayName[0].toUpperCase()
                            : 'P',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.displayName,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Status: ${p.status} • ${p.email}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AdminColors.secondaryTextLight,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                      ),
                      onPressed: () {
                        context.push(
                          '/care/users/${p.uid}/plan?name=${Uri.encodeComponent(p.displayName)}',
                        );
                      },
                      icon: const Icon(Icons.edit_note_rounded, size: 15),
                      label: const Text('Build Plan',
                          style: TextStyle(fontSize: 11.5)),
                    ),
                    const SizedBox(width: 6),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                      ),
                      onPressed: () =>
                          AdminPatientQuickDrawer.show(context, patient: p),
                      child: const Text('Triage',
                          style: TextStyle(fontSize: 11.5)),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

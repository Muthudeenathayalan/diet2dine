import 'package:flutter/material.dart';
import '../../../../core/theme/admin_colors.dart';

/// Real-time Circadian Meal Status Board Widget.
/// Displays visual time-capsules for Breakfast, Lunch, Snack, and Dinner
/// along with hydration progress and active streak for rapid clinical triage.
class AdminCircadianLiveBoard extends StatelessWidget {
  final String breakfastStatus; // 'logged', 'active', 'late', 'upcoming'
  final String lunchStatus;
  final String snackStatus;
  final String dinnerStatus;
  final String breakfastTime;
  final String lunchTime;
  final String snackTime;
  final String dinnerTime;
  final double waterLiters;
  final double targetWaterLiters;
  final int streakDays;
  final bool isInactiveFollowUpRequired;

  const AdminCircadianLiveBoard({
    super.key,
    this.breakfastStatus = 'logged',
    this.lunchStatus = 'active',
    this.snackStatus = 'upcoming',
    this.dinnerStatus = 'upcoming',
    this.breakfastTime = '11:00 AM',
    this.lunchTime = '03:00 PM',
    this.snackTime = '05:00 PM',
    this.dinnerTime = '08:30 PM',
    this.waterLiters = 2.1,
    this.targetWaterLiters = 3.0,
    this.streakDays = 5,
    this.isInactiveFollowUpRequired = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 4-Column Synchronized Circadian Timeline
        Row(
          children: [
            Expanded(
              child: _buildMealCapsule(
                name: 'Breakfast',
                time: breakfastTime,
                status: breakfastStatus,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _buildMealCapsule(
                name: 'Lunch',
                time: lunchTime,
                status: lunchStatus,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _buildMealCapsule(
                name: 'Snack',
                time: snackTime,
                status: snackStatus,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _buildMealCapsule(
                name: 'Dinner',
                time: dinnerTime,
                status: dinnerStatus,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Live Vital Hydration & Streak Bar
        Row(
          children: [
            // Water Intake Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF0284C7).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFF0284C7).withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.water_drop_rounded, size: 13, color: Color(0xFF0284C7)),
                  const SizedBox(width: 4),
                  Text(
                    '${waterLiters.toStringAsFixed(1)}L / ${targetWaterLiters.toStringAsFixed(1)}L',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0284C7),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            // Streak Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEA580C).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFFEA580C).withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.local_fire_department_rounded,
                      size: 13, color: Color(0xFFEA580C)),
                  const SizedBox(width: 3),
                  Text(
                    '$streakDays Days Streak',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFEA580C),
                    ),
                  ),
                ],
              ),
            ),

            if (isInactiveFollowUpRequired) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFFDC2626).withValues(alpha: 0.35),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 13, color: Color(0xFFDC2626)),
                    SizedBox(width: 3),
                    Text(
                      'Needs Follow-up (>24h Inactive)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildMealCapsule({
    required String name,
    required String time,
    required String status,
  }) {
    Color bg;
    Color border;
    Color textColor;
    IconData icon;
    String label;

    switch (status) {
      case 'logged':
        bg = const Color(0xFF16A34A).withValues(alpha: 0.12);
        border = const Color(0xFF16A34A).withValues(alpha: 0.3);
        textColor = const Color(0xFF15803D);
        icon = Icons.check_circle_rounded;
        label = 'Logged';
        break;
      case 'active':
        bg = const Color(0xFFD97706).withValues(alpha: 0.12);
        border = const Color(0xFFD97706).withValues(alpha: 0.35);
        textColor = const Color(0xFFB45309);
        icon = Icons.access_time_filled_rounded;
        label = 'Active';
        break;
      case 'late':
        bg = const Color(0xFFDC2626).withValues(alpha: 0.12);
        border = const Color(0xFFDC2626).withValues(alpha: 0.35);
        textColor = const Color(0xFFB91C1C);
        icon = Icons.warning_rounded;
        label = 'Late';
        break;
      default: // upcoming
        bg = Colors.black.withValues(alpha: 0.04);
        border = Colors.black.withValues(alpha: 0.08);
        textColor = AdminColors.textSecondary;
        icon = Icons.circle_outlined;
        label = time;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: textColor),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

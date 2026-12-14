import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_colors.dart';

/// Circadian Bedtime & Night Wind-down Reminder Card.
/// Reminds patients of their scheduled bedtime, countdown, and nightly wind-down protocol.
class BedtimeReminderCard extends StatefulWidget {
  final String targetBedtime; // e.g. "09:30 PM"
  final VoidCallback onLogBedtimeMeal;
  final String userId;

  const BedtimeReminderCard({
    super.key,
    this.targetBedtime = '09:30 PM',
    required this.onLogBedtimeMeal,
    this.userId = 'guest',
  });

  @override
  State<BedtimeReminderCard> createState() => _BedtimeReminderCardState();
}

class _BedtimeReminderCardState extends State<BedtimeReminderCard> {
  bool _tookInfusion = false;
  bool _screenFree = false;
  bool _tookMedication = false;

  @override
  void initState() {
    super.initState();
    _loadChecklist();
  }

  Future<void> _loadChecklist() async {
    try {
      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final prefs = await SharedPreferences.getInstance();
      final uidPrefix = widget.userId.isNotEmpty ? '${widget.userId}_' : '';
      if (mounted) {
        setState(() {
          _tookInfusion = prefs.getBool('bedtime_$uidPrefix${todayStr}_infusion') ?? false;
          _screenFree = prefs.getBool('bedtime_$uidPrefix${todayStr}_screen_free') ?? false;
          _tookMedication = prefs.getBool('bedtime_$uidPrefix${todayStr}_medication') ?? false;
        });
      }
    } catch (_) {}
  }

  Future<void> _persistChecklist() async {
    try {
      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final prefs = await SharedPreferences.getInstance();
      final uidPrefix = widget.userId.isNotEmpty ? '${widget.userId}_' : '';
      await prefs.setBool('bedtime_$uidPrefix${todayStr}_infusion', _tookInfusion);
      await prefs.setBool('bedtime_$uidPrefix${todayStr}_screen_free', _screenFree);
      await prefs.setBool('bedtime_$uidPrefix${todayStr}_medication', _tookMedication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final borderColor =
        isDark ? AppColors.borderDark : AppColors.borderLight;

    const accentPurple = Color(0xFF8B5CF6);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: accentPurple.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: accentPurple.withValues(alpha: isDark ? 0.22 : 0.08),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: accentPurple.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.bedtime_rounded,
                        color: accentPurple,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Bedtime Reminder',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: textColor,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: accentPurple.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  widget.targetBedtime,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: accentPurple,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Night circadian recovery & gut restoration',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'TONIGHT',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF10B981),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Wind-Down Clinical Checklist
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.grey.withValues(alpha: 0.10)
                  : const Color(0xFFF9F7FD),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor.withValues(alpha: 0.6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Night Wind-Down Checklist',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 8),

                _buildCheckRow(
                  label: 'Drink Bedtime Infusion (Haldi Doodh / Chamomile)',
                  icon: Icons.emoji_food_beverage_rounded,
                  value: _tookInfusion,
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    setState(() => _tookInfusion = val ?? false);
                    _persistChecklist();
                  },
                ),
                _buildCheckRow(
                  label: '30-min screen-free wind down before sleep',
                  icon: Icons.phonelink_erase_rounded,
                  value: _screenFree,
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    setState(() => _screenFree = val ?? false);
                    _persistChecklist();
                  },
                ),
                _buildCheckRow(
                  label: 'Night medications taken (if prescribed)',
                  icon: Icons.medication_rounded,
                  value: _tookMedication,
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    setState(() => _tookMedication = val ?? false);
                    _persistChecklist();
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Log Action Button
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: accentPurple,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 1,
            ),
            onPressed: widget.onLogBedtimeMeal,
            icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
            label: const Text(
              'Log Bedtime Infusion & Snack',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckRow({
    required String label,
    required IconData icon,
    required bool value,
    required ValueChanged<bool?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: Checkbox(
              value: value,
              onChanged: onChanged,
              activeColor: const Color(0xFF8B5CF6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Icon(icon, size: 14, color: Colors.grey[600]),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: value ? Colors.grey : null,
                decoration: value ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

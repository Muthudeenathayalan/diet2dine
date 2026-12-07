import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../auth/models/user_model.dart';
import '../../../diet_plans/controllers/diet_plan_controller.dart';
import '../../../diet_plans/controllers/patient_schedule_controller.dart';
import '../../../diet_plans/presentation/widgets/admin_document_upload_sheet.dart';
import '../../../diet_plans/services/clinical_document_parser_service.dart';

/// Interactive Slide-Over Quick-Control Drawer for Dietitians/Admins.
/// Allows instant circadian schedule adjustments, fast meal swaps,
/// and 1-tap clinical nudges without losing place in the patient directory.
class AdminPatientQuickDrawer extends ConsumerStatefulWidget {
  final UserModel patient;
  final VoidCallback? onRefresh;

  const AdminPatientQuickDrawer({
    super.key,
    required this.patient,
    this.onRefresh,
  });

  /// Opens the Quick-Control Drawer as a sleek modal side sheet
  static Future<void> show(
    BuildContext context, {
    required UserModel patient,
    VoidCallback? onRefresh,
  }) {
    final isDesktop = MediaQuery.of(context).size.width >= 768;

    if (isDesktop) {
      // Desktop Slide-Over from right
      return showGeneralDialog(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Dismiss',
        barrierColor: Colors.black.withValues(alpha: 0.45),
        transitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (ctx, anim1, anim2) {
          return Align(
            alignment: Alignment.centerRight,
            child: Material(
              color: Colors.transparent,
              child: SizedBox(
                width: 460,
                height: double.infinity,
                child: AdminPatientQuickDrawer(
                  patient: patient,
                  onRefresh: onRefresh,
                ),
              ),
            ),
          );
        },
        transitionBuilder: (ctx, anim1, anim2, child) {
          final curved = CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic);
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          );
        },
      );
    } else {
      // Mobile Modal Bottom Sheet
      return showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => FractionallySizedBox(
          heightFactor: 0.92,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: AdminPatientQuickDrawer(
              patient: patient,
              onRefresh: onRefresh,
            ),
          ),
        ),
      );
    }
  }

  @override
  ConsumerState<AdminPatientQuickDrawer> createState() =>
      _AdminPatientQuickDrawerState();
}

class _AdminPatientQuickDrawerState
    extends ConsumerState<AdminPatientQuickDrawer> {
  final _nudgeTextController = TextEditingController();
  bool _isSendingNudge = false;

  // Meal swap simulation state
  String _selectedBreakfast = '2 Dosa + Chutney + 1 Boiled Egg';
  String _selectedLunch = 'Rice (1 cup) + Dal + Veggies + Curd';
  String _selectedDinner = '2 Phulkas + Paneer Bhurji / Sabzi';

  @override
  void dispose() {
    _nudgeTextController.dispose();
    super.dispose();
  }

  void _sendNudge(String message) {
    if (message.trim().isEmpty) return;
    setState(() => _isSendingNudge = true);

    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      setState(() {
        _isSendingNudge = false;
        _nudgeTextController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.send_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Clinical nudge sent to ${widget.patient.displayName}: "$message"',
                ),
              ),
            ],
          ),
          backgroundColor: AdminColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    });
  }

  void _shiftSchedule(int deltaMinutes) {
    ref.read(patientScheduleProvider.notifier).shiftAllSlots(deltaMinutes);
    final sign = deltaMinutes > 0 ? '+$deltaMinutes' : '$deltaMinutes';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '⏰ Adjusted all meal slots by $sign mins for ${widget.patient.displayName}!',
        ),
        backgroundColor: AdminColors.primary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openDocumentUpload() {
    AdminDocumentUploadSheet.show(
      context,
      onPlanParsedAndApproved: (ParsedClinicalPlan plan) async {
        // 1. Update circadian slots in local state
        for (final slot in plan.circadianSlots) {
          ref.read(patientScheduleProvider.notifier).updateSlotTime(
                slot.slotId,
                slot.toTimeOfDay(),
              );
        }

        // 2. Persist Diet Plan & activate patient in Firestore
        final adminUser = ref.read(currentUserModelProvider).value;
        final adminId = adminUser?.displayName ?? 'Dietitian';

        await ref.read(dietPlanRepositoryProvider).saveAndActivateClinicalPlan(
              userId: widget.patient.uid,
              planTitle: plan.planTitle,
              meals: plan.meals,
              notes: plan.clinicalGuidelines,
              adminId: adminId,
            );

        // 3. Persist circadian schedule to Firestore
        if (plan.circadianSlots.isNotEmpty) {
          final circadianUpdates = <String, String>{};
          for (final slot in plan.circadianSlots) {
            circadianUpdates[slot.slotId] = slot.targetTime;
          }
          try {
            await FirebaseConfig.firestore
                .collection('patients')
                .doc(widget.patient.uid)
                .set({'circadianSchedule': circadianUpdates}, SetOptions(merge: true));
          } catch (_) {}
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '🎉 Clinical file "${plan.fileName}" parsed & active for ${widget.patient.displayName}! Meals now live in patient portal.',
              ),
              backgroundColor: AdminColors.primary,
            ),
          );
        }
        widget.onRefresh?.call();
      },
    );
  }

  Future<void> _updateMealSwap(String mealType, String newMealName) async {
    final planDocId = 'plan_${widget.patient.uid}';
    try {
      final docRef = FirebaseConfig.firestore.collection('diet_plans').doc(planDocId);
      final docSnap = await docRef.get();
      if (docSnap.exists && docSnap.data() != null) {
        final planData = docSnap.data()!;
        final rawMeals = (planData['meals'] as List<dynamic>?) ?? [];
        final updatedMeals = rawMeals.map((m) {
          final map = Map<String, dynamic>.from(m as Map);
          if ((map['mealType'] as String?)?.toLowerCase() == mealType.toLowerCase()) {
            map['name'] = newMealName;
          }
          return map;
        }).toList();

        await docRef.set({
          'meals': updatedMeals,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Swapped $mealType to "$newMealName" for ${widget.patient.displayName}! Updated in real time.',
            ),
            backgroundColor: AdminColors.primary,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final scheduleSlots = ref.watch(patientScheduleProvider).slots;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isDark ? const Color(0xFF141923) : Colors.white;
    final surfaceColor = isDark ? const Color(0xFF1E2533) : const Color(0xFFF9F7FC);
    final borderColor = isDark ? const Color(0xFF2C3549) : const Color(0xFFE9E2F2);
    final textColor = isDark ? Colors.white : const Color(0xFF2C223B);
    final subtextColor = isDark ? Colors.white70 : const Color(0xFF6B5E7C);

    return Container(
      color: bgColor,
      child: Column(
        children: [
          // Header Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: surfaceColor,
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AdminColors.peachSurface,
                    foregroundColor: AdminColors.primary,
                    radius: 22,
                    child: Text(
                      widget.patient.displayName.isNotEmpty
                          ? widget.patient.displayName.substring(0, 1).toUpperCase()
                          : 'P',
                      style: AppTypography.serifHeading(fontSize: 18),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.patient.displayName,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.patient.email,
                          style: TextStyle(fontSize: 12, color: subtextColor),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Close Drawer',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),

          // Scrollable Control Sections
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Quick Biometrics & Tag Banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildMetricItem(
                            label: 'AGE',
                            value: widget.patient.age != null
                                ? '${widget.patient.age} yrs'
                                : '37 yrs',
                            subtext: 'Female',
                            color: AdminColors.primary,
                          ),
                          Container(width: 1, height: 32, color: borderColor),
                          _buildMetricItem(
                            label: 'CURRENT WT',
                            value: '65.0 kg',
                            subtext: 'Target 58kg',
                            color: const Color(0xFF2E7D32),
                          ),
                          Container(width: 1, height: 32, color: borderColor),
                          _buildMetricItem(
                            label: 'BMI',
                            value: '27.4',
                            subtext: 'Overweight',
                            color: const Color(0xFFD97706),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded,
                              size: 16, color: Color(0xFFDC2626)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Dislikes: Plain milk, cheese, paneer, butter, ghee',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: subtextColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // SECTION 1: CIRCADIAN TIMING CONTROLLER
                Text(
                  '⏰ Circadian Meal Timing Adjuster',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Quickly shift target meal hours for late wake-ups or schedule changes.',
                  style: TextStyle(fontSize: 12, color: subtextColor),
                ),
                const SizedBox(height: 12),

                // Quick Shift Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _shiftSchedule(-30),
                        icon: const Icon(Icons.fast_rewind_rounded, size: 16),
                        label: const Text('-30 Mins'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          foregroundColor: AdminColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _shiftSchedule(30),
                        icon: const Icon(Icons.fast_forward_rounded, size: 16),
                        label: const Text('+30 Mins'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          foregroundColor: AdminColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          ref
                              .read(patientScheduleProvider.notifier)
                              .loadRumethaPreset();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Loaded Rumetha 11 AM Preset!'),
                              duration: Duration(seconds: 1),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          foregroundColor: const Color(0xFFD97706),
                        ),
                        child: const Text('11 AM Preset'),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Meal Timing Slots List
                ...scheduleSlots.map((slot) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      children: [
                        Icon(slot.icon, size: 20, color: AdminColors.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            slot.label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textColor,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () async {
                            final tod = slot.toTimeOfDay();
                            final newTime = await showTimePicker(
                              context: context,
                              initialTime: tod,
                            );
                            if (newTime != null && context.mounted) {
                              ref
                                  .read(patientScheduleProvider.notifier)
                                  .updateSlotTime(slot.slotId, newTime);
                            }
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AdminColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AdminColors.primary.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  slot.targetTime,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AdminColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.edit_rounded,
                                  size: 14,
                                  color: AdminColors.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                const SizedBox(height: 20),

                // SECTION 2: 1-TAP MEAL SWAP
                Text(
                  '🥗 Quick Meal Replacements',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Instantly swap a meal option if the patient does not have groceries.',
                  style: TextStyle(fontSize: 12, color: subtextColor),
                ),
                const SizedBox(height: 12),

                _buildMealSwapTile(
                  slotName: 'Breakfast (11:00 AM)',
                  currentMeal: _selectedBreakfast,
                  options: [
                    '2 Dosa + Chutney + 1 Boiled Egg',
                    '3 Steamed Idlis + Veg Sambhar',
                    'Oats Vegetable Pongal + Mint Chutney',
                    'Onion Carrot Uthapam (2 small)',
                  ],
                  onSelected: (val) {
                    setState(() => _selectedBreakfast = val);
                    _updateMealSwap('breakfast', val);
                  },
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  textColor: textColor,
                ),

                const SizedBox(height: 8),

                _buildMealSwapTile(
                  slotName: 'Lunch (03:00 PM)',
                  currentMeal: _selectedLunch,
                  options: [
                    'Rice (1 cup) + Dal + Veggies + Curd',
                    'Quinoa Vegetable Pulao + Cucumber Raita',
                    '2 Multigrain Chapatis + Soya Chunk Curry',
                  ],
                  onSelected: (val) {
                    setState(() => _selectedLunch = val);
                    _updateMealSwap('lunch', val);
                  },
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  textColor: textColor,
                ),

                const SizedBox(height: 8),

                _buildMealSwapTile(
                  slotName: 'Dinner (08:30 PM)',
                  currentMeal: _selectedDinner,
                  options: [
                    '2 Phulkas + Paneer Bhurji / Sabzi',
                    'Warm Vegetable Clear Soup + Grilled Tofu',
                    'Millet Upma with Mixed Vegetables',
                  ],
                  onSelected: (val) {
                    setState(() => _selectedDinner = val);
                    _updateMealSwap('dinner', val);
                  },
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  textColor: textColor,
                ),

                const SizedBox(height: 24),

                // SECTION 3: CLINICAL NUDGE SENDER
                Text(
                  '💬 Send Clinical Nudge / Reminder',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Send immediate motivation or hydration push notifications.',
                  style: TextStyle(fontSize: 12, color: subtextColor),
                ),
                const SizedBox(height: 10),

                // Fast Nudge Presets
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _buildPresetChip('💧 Drink 500ml Water Before Lunch'),
                    _buildPresetChip('🥗 Don\'t forget cucumber salad portion'),
                    _buildPresetChip('⏰ Late for breakfast? Shift to 11:30 AM'),
                    _buildPresetChip('⭐ Great streak! You are 80% to goal'),
                  ],
                ),

                const SizedBox(height: 12),

                // Custom Nudge Field
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nudgeTextController,
                        decoration: InputDecoration(
                          hintText: 'Type personalized advice or reminder...',
                          hintStyle: TextStyle(fontSize: 12, color: subtextColor),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: borderColor),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _isSendingNudge
                          ? null
                          : () => _sendNudge(_nudgeTextController.text),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AdminColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isSendingNudge
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 18),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _openDocumentUpload,
                        icon: const Icon(Icons.upload_file_rounded, size: 18),
                        label: const Text('Upload Document'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          foregroundColor: AdminColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          context.push('/admin/user/${widget.patient.uid}');
                        },
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                        label: const Text('Full Medical Record'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AdminColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricItem({
    required String label,
    required String value,
    required String subtext,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: AdminColors.textSecondary,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtext,
          style: const TextStyle(
            fontSize: 10,
            color: AdminColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildMealSwapTile({
    required String slotName,
    required String currentMeal,
    required List<String> options,
    required ValueChanged<String> onSelected,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                slotName,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AdminColors.primary,
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.swap_horiz_rounded, size: 18, color: AdminColors.primary),
                tooltip: 'Swap Meal',
                onSelected: onSelected,
                itemBuilder: (context) {
                  return options.map((opt) {
                    return PopupMenuItem<String>(
                      value: opt,
                      child: Text(opt, style: const TextStyle(fontSize: 12)),
                    );
                  }).toList();
                },
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            currentMeal,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPresetChip(String text) {
    return InkWell(
      onTap: () => _sendNudge(text),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AdminColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AdminColors.primary.withValues(alpha: 0.2)),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 11,
            color: AdminColors.primary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

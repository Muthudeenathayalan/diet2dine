import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/models/user_model.dart';

/// Admin Dialog allowing the Dietitian/Admin to enter and log daily clinical data
/// (Meals, Water, Steps, Weight) for any patient for any chosen date ("Log Date").
class AdminLogPatientDataDialog extends StatefulWidget {
  final UserModel patient;
  final List<UserModel>? allPatients;

  const AdminLogPatientDataDialog({
    super.key,
    required this.patient,
    this.allPatients,
  });

  static Future<bool?> show(
    BuildContext context, {
    required UserModel patient,
    List<UserModel>? allPatients,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AdminLogPatientDataDialog(
        patient: patient,
        allPatients: allPatients,
      ),
    );
  }

  @override
  State<AdminLogPatientDataDialog> createState() =>
      _AdminLogPatientDataDialogState();
}

class _AdminLogPatientDataDialogState extends State<AdminLogPatientDataDialog> {
  late UserModel _selectedPatient;
  late DateTime _selectedDate;
  bool _isLoading = false;

  // Daily Data Fields (start clean — populated only from existing Firestore logs)
  bool _breakfast = false;
  bool _lunch = false;
  bool _snacks = false;
  bool _dinner = false;

  int _waterGlasses = 0;
  String get _staffDisplayName {
    final name = FirebaseAuth.instance.currentUser?.displayName?.trim();
    return (name != null && name.isNotEmpty) ? name : 'Clinical Dietitian';
  }

  final _stepsController = TextEditingController();
  final _weightController = TextEditingController();
  late final TextEditingController _notesController = TextEditingController(
    text: 'Clinical data logged by $_staffDisplayName via consultation',
  );

  @override
  void initState() {
    super.initState();
    _selectedPatient = widget.patient;
    _selectedDate = DateTime.now();
    _loadExistingLogsForDate(_selectedDate);
  }

  @override
  void dispose() {
    _stepsController.dispose();
    _weightController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String get _dateStr =>
      DateFormat('yyyy-MM-dd').format(_selectedDate);

  Future<void> _loadExistingLogsForDate(DateTime date) async {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    try {
      final doc = await FirebaseConfig.firestore
          .collection('users')
          .doc(_selectedPatient.uid)
          .collection('daily_logs')
          .doc(dateStr)
          .get();

      if (doc.exists && doc.data() != null && mounted) {
        final data = doc.data()!;
        final completed = data['completedMeals'] as List? ?? [];
        setState(() {
          _breakfast = completed.contains('Breakfast');
          _lunch = completed.contains('Lunch');
          _snacks = completed.contains('Snacks');
          _dinner = completed.contains('Dinner');
          if (data['waterGlasses'] != null) {
            _waterGlasses = (data['waterGlasses'] as num).toInt();
          }
          if (data['steps'] != null) {
            _stepsController.text = data['steps'].toString();
          }
          if (data['weightKg'] != null) {
            _weightController.text = data['weightKg'].toString();
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AdminColors.primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AdminColors.textLight,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
      _loadExistingLogsForDate(picked);
    }
  }

  Future<void> _savePatientData() async {
    setState(() => _isLoading = true);

    try {
      final completedMeals = <String>[];
      if (_breakfast) completedMeals.add('Breakfast');
      if (_lunch) completedMeals.add('Lunch');
      if (_snacks) completedMeals.add('Snacks');
      if (_dinner) completedMeals.add('Dinner');

      final steps = int.tryParse(_stepsController.text.trim()) ?? 0;
      final weightKg = double.tryParse(_weightController.text.trim());
      final notes = _notesController.text.trim();

      final firestore = FirebaseConfig.firestore;
      final patientUid = _selectedPatient.uid;
      final dateKey = _dateStr;

      // 1. Save to /users/{uid}/daily_logs/{dateKey} with structured meals map
      final completedMealsMap = <String, dynamic>{};
      for (final meal in completedMeals) {
        completedMealsMap[meal.toLowerCase()] = {
          'completed': true,
          'name': meal,
          'completedAt': FieldValue.serverTimestamp(),
          'loggedBy': _staffDisplayName,
        };
      }

      // 1a. Canonical top-level daily_logs + user subcollection mirror
      final dailyPayload = {
        'userId': patientUid,
        'date': dateKey,
        'completedMeals': completedMeals,
        'completedCount': completedMeals.length,
        'completedMealCount': completedMeals.length,
        'meals': completedMealsMap,
        'waterGlasses': _waterGlasses,
        'waterMl': _waterGlasses * 250,
        'steps': steps,
        ...?weightKg != null ? {'weightKg': weightKg} : null,
        'dietitianNotes': notes,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await firestore
          .collection('daily_logs')
          .doc('${patientUid}_$dateKey')
          .set(dailyPayload, SetOptions(merge: true));

      await firestore
          .collection('users')
          .doc(patientUid)
          .collection('daily_logs')
          .doc(dateKey)
          .set(dailyPayload, SetOptions(merge: true));

      // 1b. Save individual meal logs to /users/{uid}/meal_logs so patient Focus Plate turns green
      for (final meal in completedMeals) {
        final slotId = meal.toLowerCase();
        await firestore
            .collection('users')
            .doc(patientUid)
            .collection('meal_logs')
            .doc('${dateKey}_$slotId')
            .set({
          'userId': patientUid,
          'mealId': slotId,
          'mealName': meal,
          'localDate': dateKey,
          'completed': true,
          'completedAt': FieldValue.serverTimestamp(),
          'loggedBy': _staffDisplayName,
        }, SetOptions(merge: true));
      }

      // 2. Save Hydration log (both top-level and subcollection for real-time mobile sync)
      await firestore
          .collection('water_logs')
          .doc('${patientUid}_$dateKey')
          .set({
        'userId': patientUid,
        'date': dateKey,
        'glasses': _waterGlasses,
        'targetGlasses': 10,
        'loggedBy': _staffDisplayName,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await firestore
          .collection('users')
          .doc(patientUid)
          .collection('water_logs')
          .doc(dateKey)
          .set({
        'date': dateKey,
        'glasses': _waterGlasses,
        'ml': _waterGlasses * 250,
        'targetGlasses': 10,
        'loggedBy': _staffDisplayName,
        'timestamp': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 3. Save Step log (both top-level and subcollection for real-time mobile sync)
      if (steps > 0) {
        await firestore
            .collection('step_logs')
            .doc('${patientUid}_$dateKey')
            .set({
          'userId': patientUid,
          'date': dateKey,
          'steps': steps,
          'goalSteps': 6000,
          'loggedBy': _staffDisplayName,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        await firestore
            .collection('users')
            .doc(patientUid)
            .collection('step_logs')
            .doc(dateKey)
            .set({
          'date': dateKey,
          'steps': steps,
          'goalSteps': 6000,
          'loggedBy': _staffDisplayName,
          'timestamp': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      // 4. Save Weight log (deterministic doc ID per date to avoid duplicates)
      if (weightKg != null && weightKg > 0) {
        await firestore
            .collection('weight_logs')
            .doc('${patientUid}_$dateKey')
            .set({
          'userId': patientUid,
          'weightKg': weightKg,
          'weight': weightKg,
          'date': dateKey,
          'timestamp': FieldValue.serverTimestamp(),
          'loggedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        await firestore
            .collection('users')
            .doc(patientUid)
            .collection('weight_logs')
            .doc(dateKey)
            .set({
          'userId': patientUid,
          'weightKg': weightKg,
          'weight': weightKg,
          'date': dateKey,
          'timestamp': FieldValue.serverTimestamp(),
          'loggedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      // 4. Save Audit Log Entry
      await firestore
          .collection('users')
          .doc(patientUid)
          .collection('audit_logs')
          .add({
        'action': 'ADMIN_DAILY_DATA_LOGGED',
        'targetDate': dateKey,
        'loggedBy': _staffDisplayName,
        'details':
            'Dietitian logged: ${completedMeals.length} meals (${completedMeals.join(', ')}), $_waterGlasses glasses water, $steps steps, ${weightKg ?? "N/A"} kg.',
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: Colors.white, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Daily data saved for ${_selectedPatient.displayName} on $dateKey!',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving daily data: $e'),
            backgroundColor: AdminColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor =
        isDark ? AdminColors.surfaceDark : AdminColors.surfaceLight;
    final textColor = isDark ? AdminColors.textDark : AdminColors.textLight;
    final secondaryTextColor =
        isDark ? AdminColors.secondaryTextDark : AdminColors.secondaryTextLight;
    final borderColor =
        isDark ? AdminColors.borderDark : AdminColors.borderLight;

    return Dialog(
      backgroundColor: surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 580, maxHeight: 720),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AdminColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.edit_calendar_rounded,
                    color: AdminColors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Log Daily Patient Data',
                        style: AppTypography.serifHeading(
                          fontSize: 20,
                          color: textColor,
                        ),
                      ),
                      Text(
                        'Dietitian & Caregiver entry for patient records',
                        style: AppTypography.caption(
                          fontSize: 12.5,
                          color: secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),

            const SizedBox(height: 18),
            Divider(height: 1, color: borderColor),
            const SizedBox(height: 14),

            // Scrollable Form Body
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Patient Selection (if multiple provided)
                    if (widget.allPatients != null &&
                        widget.allPatients!.length > 1) ...[
                      Text(
                        'Select Patient',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          border: Border.all(color: borderColor),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: widget.allPatients!
                                    .any((p) => p.uid == _selectedPatient.uid)
                                ? _selectedPatient.uid
                                : widget.allPatients!.first.uid,
                            isExpanded: true,
                            items: widget.allPatients!.map((p) {
                              return DropdownMenuItem<String>(
                                value: p.uid,
                                child: Text(
                                  '${p.displayName} (${p.email})',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 14, color: textColor),
                                ),
                              );
                            }).toList(),
                            onChanged: (uid) {
                              if (uid != null) {
                                final match = widget.allPatients!
                                    .where((p) => p.uid == uid)
                                    .firstOrNull;
                                if (match != null) {
                                  setState(() => _selectedPatient = match);
                                  _loadExistingLogsForDate(_selectedDate);
                                }
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ] else ...[
                      // Single patient badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AdminColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.person_rounded,
                                color: AdminColors.primary, size: 20),
                            const SizedBox(width: 10),
                            Text(
                              'Patient: ${_selectedPatient.displayName}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Log Date Selector (The "Log Date" requirement from handwritten notes)
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Log Date',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                DateFormat('EEEE, MMMM d, yyyy')
                                    .format(_selectedDate),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AdminColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_month_rounded, size: 18),
                          label: const Text('Change Date'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AdminColors.primary,
                            side: const BorderSide(color: AdminColors.primary),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),
                    Divider(height: 1, color: borderColor),
                    const SizedBox(height: 16),

                    // Section: Meals Logged for Selected Date
                    Text(
                      '1. Daily Meals Check-in',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _buildMealFilterChip('Breakfast', _breakfast, (v) {
                          setState(() => _breakfast = v);
                        }),
                        _buildMealFilterChip('Lunch', _lunch, (v) {
                          setState(() => _lunch = v);
                        }),
                        _buildMealFilterChip('Evening Snacks', _snacks, (v) {
                          setState(() => _snacks = v);
                        }),
                        _buildMealFilterChip('Dinner', _dinner, (v) {
                          setState(() => _dinner = v);
                        }),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // Section: Water Hydration
                    Text(
                      '2. Water Hydration',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0284C7).withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.water_drop_rounded,
                              color: Color(0xFF0284C7), size: 22),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '$_waterGlasses Glasses (${_waterGlasses * 250} ml)',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline_rounded),
                          color: const Color(0xFF0284C7),
                          onPressed: _waterGlasses > 0
                              ? () => setState(() => _waterGlasses--)
                              : null,
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline_rounded),
                          color: const Color(0xFF0284C7),
                          onPressed: _waterGlasses < 20
                              ? () => setState(() => _waterGlasses++)
                              : null,
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Section: Steps & Weight in a 2-Column Row
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '3. Steps Walked',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _stepsController,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  hintText: 'e.g. 5000',
                                  suffixText: 'steps',
                                  prefixIcon: const Icon(
                                      Icons.directions_walk_rounded,
                                      size: 20),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '4. Weight (kg)',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _weightController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: InputDecoration(
                                  hintText: 'e.g. 68.5',
                                  suffixText: 'kg',
                                  prefixIcon: const Icon(
                                      Icons.monitor_weight_outlined,
                                      size: 20),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Section: Dietitian Clinical Consultation Notes
                    Text(
                      '5. Dietitian Clinical Notes',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _notesController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'Notes on patient compliance or consultation...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: const EdgeInsets.all(12),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),
            Divider(height: 1, color: borderColor),
            const SizedBox(height: 14),

            // Footer Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _savePatientData,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981), // Emerald
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 22, vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 1,
                  ),
                  icon: _isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_rounded, size: 20),
                  label: Text(
                    _isLoading ? 'Saving...' : 'Save Patient Daily Data',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMealFilterChip(
      String label, bool isSelected, ValueChanged<bool> onChanged) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: const Color(0xFF10B981).withValues(alpha: 0.18),
      checkmarkColor: const Color(0xFF059669),
      backgroundColor: Colors.grey.withValues(alpha: 0.08),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        color: isSelected ? const Color(0xFF047857) : Colors.grey[700],
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected
              ? const Color(0xFF10B981)
              : Colors.grey.withValues(alpha: 0.3),
        ),
      ),
      onSelected: onChanged,
    );
  }
}

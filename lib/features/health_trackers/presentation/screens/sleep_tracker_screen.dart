import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/nourish_button.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';
import 'package:diet2dine/core/widgets/nourish_text_field.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/health_trackers/controllers/health_tracker_controllers.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/health_trackers/repositories/health_tracker_repository.dart';

class SleepTrackerScreen extends ConsumerWidget {
  const SleepTrackerScreen({super.key});

  void _showLogDialog(BuildContext context, WidgetRef ref, {SleepLog? existing}) {
    final bedPresets = <(String label, TimeOfDay bed, TimeOfDay wake)>[
      ('10:00 PM – 06:00 AM', const TimeOfDay(hour: 22, minute: 0), const TimeOfDay(hour: 6, minute: 0)),
      ('10:30 PM – 06:00 AM', const TimeOfDay(hour: 22, minute: 30), const TimeOfDay(hour: 6, minute: 0)),
      ('11:00 PM – 06:30 AM', const TimeOfDay(hour: 23, minute: 0), const TimeOfDay(hour: 6, minute: 30)),
    ];

    TimeOfDay selectedBedtime =
        (existing != null ? SleepLog.parseTimeString(existing.bedtime) : null) ??
        const TimeOfDay(hour: 22, minute: 30);
    TimeOfDay selectedWakeTime =
        (existing != null ? SleepLog.parseTimeString(existing.wakeTime) : null) ??
        const TimeOfDay(hour: 6, minute: 0);

    String selectedScheduleOption = 'Custom';
    for (final p in bedPresets) {
      if (p.$2.hour == selectedBedtime.hour &&
          p.$2.minute == selectedBedtime.minute &&
          p.$3.hour == selectedWakeTime.hour &&
          p.$3.minute == selectedWakeTime.minute &&
          !(existing?.isCustomTime ?? false)) {
        selectedScheduleOption = p.$1;
        break;
      }
    }
    if (existing == null) {
      selectedScheduleOption = bedPresets[1].$1;
    }

    final customBedController = TextEditingController(
      text: SleepLog.formatTimeOfDay(selectedBedtime),
    );
    final customWakeController = TextEditingController(
      text: SleepLog.formatTimeOfDay(selectedWakeTime),
    );
    String quality = existing?.quality ?? 'Good';
    if (!['Good', 'Fair', 'Restless'].contains(quality)) {
      quality = 'Good';
    }
    String? errorMessage;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final isCustom = selectedScheduleOption == 'Custom';
          final parsedBed = isCustom
              ? SleepLog.parseTimeString(customBedController.text)
              : selectedBedtime;
          final parsedWake = isCustom
              ? SleepLog.parseTimeString(customWakeController.text)
              : selectedWakeTime;
          final calculatedHours = (parsedBed != null && parsedWake != null)
              ? SleepLog.calculateDurationHours(parsedBed, parsedWake)
              : null;

          return AlertDialog(
            backgroundColor: AppColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              'Log Sleep Schedule',
              style: AppTypography.serifHeading(fontSize: 20),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedScheduleOption,
                    decoration: const InputDecoration(
                      labelText: 'Sleep Window Preset',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      ...bedPresets.map(
                        (p) => DropdownMenuItem(value: p.$1, child: Text(p.$1)),
                      ),
                      const DropdownMenuItem(
                        value: 'Custom',
                        child: Text('Custom Sleep & Wake Times'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() {
                        selectedScheduleOption = val;
                        errorMessage = null;
                        if (val != 'Custom') {
                          final match = bedPresets.firstWhere((p) => p.$1 == val);
                          selectedBedtime = match.$2;
                          selectedWakeTime = match.$3;
                          customBedController.text =
                              SleepLog.formatTimeOfDay(match.$2);
                          customWakeController.text =
                              SleepLog.formatTimeOfDay(match.$3);
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  if (isCustom) ...[
                    Row(
                      children: [
                        Expanded(
                          child: NourishTextField(
                            label: 'Sleep Time (e.g. 10:45 PM or 22:45)',
                            hintText: '10:45 PM',
                            controller: customBedController,
                            onChanged: (_) => setState(() => errorMessage = null),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Pick Sleep Time',
                          icon: const Icon(
                            Icons.access_time_rounded,
                            color: AppColors.primary,
                          ),
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: parsedBed ?? selectedBedtime,
                            );
                            if (picked != null && ctx.mounted) {
                              setState(() {
                                selectedBedtime = picked;
                                customBedController.text =
                                    SleepLog.formatTimeOfDay(picked);
                                errorMessage = null;
                              });
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: NourishTextField(
                            label: 'Wake-Up Time (e.g. 06:30 AM or 06:30)',
                            hintText: '06:30 AM',
                            controller: customWakeController,
                            onChanged: (_) => setState(() => errorMessage = null),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Pick Wake-Up Time',
                          icon: const Icon(
                            Icons.wb_sunny_outlined,
                            color: AppColors.primary,
                          ),
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: parsedWake ?? selectedWakeTime,
                            );
                            if (picked != null && ctx.mounted) {
                              setState(() {
                                selectedWakeTime = picked;
                                customWakeController.text =
                                    SleepLog.formatTimeOfDay(picked);
                                errorMessage = null;
                              });
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.peachSurface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Calculated Duration',
                          style: AppTypography.caption(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          calculatedHours != null
                              ? '${calculatedHours.toStringAsFixed(1)} Hours'
                              : 'Enter valid times',
                          style: AppTypography.title(
                            fontSize: 15,
                            color: calculatedHours != null
                                ? AppColors.primary
                                : AppColors.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      errorMessage!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: quality,
                    decoration: const InputDecoration(
                      labelText: 'Sleep Quality',
                      border: OutlineInputBorder(),
                    ),
                    items: ['Good', 'Fair', 'Restless']
                        .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => quality = val);
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.of(ctx).pop(),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                onPressed: isSaving
                    ? null
                    : () async {
                        final bedTod = isCustom
                            ? SleepLog.parseTimeString(customBedController.text)
                            : selectedBedtime;
                        final wakeTod = isCustom
                            ? SleepLog.parseTimeString(customWakeController.text)
                            : selectedWakeTime;
                        if (bedTod == null || wakeTod == null) {
                          setState(() {
                            errorMessage =
                                'Use valid 12h (e.g. 10:30 PM) or 24h (e.g. 22:30) times.';
                          });
                          return;
                        }
                        final uid =
                            ref.read(currentUserModelProvider).value?.uid ??
                            ref.read(authStateProvider).value?.uid;
                        if (uid == null || uid.isEmpty) {
                          setState(() {
                            errorMessage =
                                'Please wait a moment or sign in again to save sleep.';
                          });
                          return;
                        }
                        setState(() {
                          isSaving = true;
                          errorMessage = null;
                        });
                        final computedHours = SleepLog.calculateDurationHours(
                          bedTod,
                          wakeTod,
                        );
                        final todayStr = DateFormat(
                          'yyyy-MM-dd',
                        ).format(DateTime.now());
                        final log = SleepLog(
                          id: '${uid}_$todayStr',
                          userId: uid,
                          date: todayStr,
                          hours: computedHours,
                          bedtime: SleepLog.formatTimeOfDay(bedTod),
                          wakeTime: SleepLog.formatTimeOfDay(wakeTod),
                          quality: quality,
                          isCustomTime: isCustom,
                        );
                        try {
                          await ref
                              .read(healthTrackerRepositoryProvider)
                              .logSleep(log);
                          ref.invalidate(todaySleepProvider);
                          ref.invalidate(sleepHistoryProvider);
                          if (ctx.mounted) Navigator.of(ctx).pop();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Saved sleep log (${computedHours.toStringAsFixed(1)} hrs • $quality)',
                                ),
                                backgroundColor: AppColors.primary,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        } catch (e) {
                          if (ctx.mounted) {
                            setState(() {
                              isSaving = false;
                              errorMessage = 'Could not save sleep log: $e';
                            });
                          }
                        }
                      },
                child: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Save Sleep Log',
                        style: TextStyle(color: Colors.white),
                      ),
              ),
            ],
          );
        },
      ),
    ).then((_) {
      customBedController.dispose();
      customWakeController.dispose();
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sleepAsync = ref.watch(todaySleepProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Sleep Rest',
          style: AppTypography.serifHeading(fontSize: 22),
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
            sleepAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (e, _) => Text('Error: $e'),
              data: (log) {
                final hasLog = log != null;
                final hours = log?.hours;
                final quality = log?.quality ?? 'Not recorded';
                final bedtime = log?.bedtime ?? '--:--';
                final wakeTime = log?.wakeTime ?? '--:--';
                final history = ref.watch(sleepHistoryProvider).value ?? const <SleepLog>[];

                return Column(
                  children: [
                    NourishCard(
                      backgroundColor: AppColors.peachSurface,
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Icon(
                              Icons.nightlight_round,
                              size: 48,
                              color: Colors.indigo,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            hasLog ? '${hours!.toStringAsFixed(1)} Hours' : 'Not Logged Yet',
                            style: AppTypography.serifHeading(
                              fontSize: hasLog ? 32 : 26,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            hasLog
                                ? 'Quality: $quality Sleep'
                                : 'Tap below to record today\'s sleep',
                            style: AppTypography.caption(fontSize: 15),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              Column(
                                children: [
                                  Text(
                                    bedtime,
                                    style: AppTypography.title(
                                      fontSize: 16,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  Text(
                                    'Bedtime',
                                    style: AppTypography.caption(fontSize: 13),
                                  ),
                                ],
                              ),
                              Container(
                                width: 1,
                                height: 32,
                                color: AppColors.border,
                              ),
                              Column(
                                children: [
                                  Text(
                                    wakeTime,
                                    style: AppTypography.title(
                                      fontSize: 16,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  Text(
                                    'Wake Time',
                                    style: AppTypography.caption(fontSize: 13),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          NourishButton(
                            text: log != null
                                ? 'Update Sleep Schedule'
                                : 'Log Sleep Schedule',
                            icon: Icons.edit,
                            onPressed: () =>
                                _showLogDialog(context, ref, existing: log),
                          ),
                          if (log != null) ...[
                            const SizedBox(height: 10),
                            TextButton.icon(
                              onPressed: () =>
                                  _confirmDeleteSleep(context, ref, log),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: Colors.redAccent,
                              ),
                              label: const Text(
                                'Delete Today\'s Sleep Log',
                                style: TextStyle(color: Colors.redAccent),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    NourishCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.bedtime_outlined,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Nutrition & Sleep Connection',
                                style: AppTypography.title(fontSize: 18),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Eating dinner at least 2 to 3 hours before sleeping allows your digestive system to rest, reducing acid reflux and optimizing melatonin production for restorative deep sleep.',
                            style: AppTypography.body(fontSize: 15),
                          ),
                        ],
                      ),
                    ),
                    if (history.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      NourishCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Recent Sleep Logs',
                              style: AppTypography.title(fontSize: 16),
                            ),
                            const SizedBox(height: 10),
                            ...history.take(7).map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      item.date,
                                      style: AppTypography.caption(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        '${item.bedtime} – ${item.wakeTime}',
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: AppTypography.caption(fontSize: 12),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        '${item.hours.toStringAsFixed(1)} hrs (${item.quality})',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: Colors.redAccent,
                                      ),
                                      tooltip: 'Delete sleep log',
                                      constraints: const BoxConstraints(
                                        minWidth: 32,
                                        minHeight: 32,
                                      ),
                                      padding: EdgeInsets.zero,
                                      onPressed: () =>
                                          _confirmDeleteSleep(context, ref, item),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ),
  ),
);
  }

  Future<void> _confirmDeleteSleep(
    BuildContext context,
    WidgetRef ref,
    SleepLog item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Sleep Log'),
        content: Text(
          'Delete sleep log (${item.hours.toStringAsFixed(1)} hrs) for ${item.date}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(healthTrackerRepositoryProvider).deleteSleepLog(
            logId: item.id,
            userId: item.userId,
            date: item.date,
          );
      ref.invalidate(todaySleepProvider);
      ref.invalidate(sleepHistoryProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sleep log deleted.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete sleep log: $e')),
        );
      }
    }
  }
}

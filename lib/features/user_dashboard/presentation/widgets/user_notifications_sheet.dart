import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/firebase/firebase_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/controllers/auth_controller.dart';

class PatientNotificationItem {
  final String id;
  final String title;
  final String body;
  final String type;
  final bool read;
  final DateTime? createdAt;

  const PatientNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.read,
    this.createdAt,
  });

  factory PatientNotificationItem.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    DateTime? ts;
    final rawTs = data['createdAt'];
    if (rawTs is Timestamp) {
      ts = rawTs.toDate();
    } else if (rawTs is String) {
      ts = DateTime.tryParse(rawTs);
    }
    return PatientNotificationItem(
      id: doc.id,
      title: (data['title'] as String? ?? 'Care Update').trim(),
      body: (data['body'] as String? ?? '').trim(),
      type: (data['type'] as String? ?? 'general').trim(),
      read: data['read'] == true,
      createdAt: ts,
    );
  }
}

final userNotificationsProvider = StreamProvider<List<PatientNotificationItem>>((
  ref,
) {
  if (!FirebaseConfig.isFirebaseInitialized) {
    return Stream.value(const <PatientNotificationItem>[]);
  }
  final uid =
      ref.watch(authStateProvider).value?.uid ??
      ref.watch(currentUserModelProvider).value?.uid;
  if (uid == null || uid.isEmpty) {
    return Stream.value(const <PatientNotificationItem>[]);
  }
  return FirebaseConfig.firestore
      .collection('users')
      .doc(uid)
      .collection('notifications')
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((d) => PatientNotificationItem.fromDoc(d))
            .toList(growable: false),
      )
      .handleError((_, _) => const <PatientNotificationItem>[]);
});

class NotificationsBellButton extends ConsumerWidget {
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? iconColor;

  const NotificationsBellButton({
    super.key,
    this.backgroundColor,
    this.borderColor,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(userNotificationsProvider).value ?? const [];
    final unreadCount = items.where((n) => !n.read).length;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final effectiveBg =
        backgroundColor ??
        (isDark
            ? AppColors.selectedSurfaceDark
            : AppColors.selectedSurfaceLight);
    final effectiveBorder =
        borderColor ??
        (isDark ? AppColors.borderDark : AppColors.borderLight);
    final effectiveIconColor = iconColor ?? primaryColor;

    return IconButton(
      onPressed: () => UserNotificationsSheet.show(context),
      tooltip: unreadCount > 0
          ? 'Notifications ($unreadCount unread)'
          : 'Notifications',
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: effectiveBg,
              border: Border.all(color: effectiveBorder, width: 1.2),
            ),
            child: Icon(
              unreadCount > 0
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_none_rounded,
              size: 21,
              color: effectiveIconColor,
            ),
          ),
          if (unreadCount > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 1.4),
                ),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                child: Text(
                  unreadCount > 9 ? '9+' : '$unreadCount',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class UserNotificationsSheet extends ConsumerWidget {
  const UserNotificationsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const UserNotificationsSheet(),
    );
  }

  Future<void> _markAllRead(String uid, List<PatientNotificationItem> items) async {
    if (!FirebaseConfig.isFirebaseInitialized || uid.isEmpty) return;
    final unread = items.where((i) => !i.read).toList();
    if (unread.isEmpty) return;
    final db = FirebaseConfig.firestore;
    final batch = db.batch();
    final col = db.collection('users').doc(uid).collection('notifications');
    for (final n in unread) {
      batch.set(col.doc(n.id), {'read': true}, SetOptions(merge: true));
    }
    await batch.commit();
  }

  Future<void> _markRead(String uid, PatientNotificationItem item) async {
    if (!FirebaseConfig.isFirebaseInitialized || uid.isEmpty || item.read) {
      return;
    }
    await FirebaseConfig.firestore
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .doc(item.id)
        .set({'read': true}, SetOptions(merge: true));
  }

  Future<void> _deleteItem(String uid, String id) async {
    if (!FirebaseConfig.isFirebaseInitialized || uid.isEmpty) return;
    await FirebaseConfig.firestore
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .doc(id)
        .delete();
  }

  (IconData, Color) _styleForType(String type) {
    switch (type) {
      case 'plan_published':
        return (Icons.restaurant_menu_rounded, const Color(0xFF059669));
      case 'meal_feedback':
        return (Icons.rate_review_rounded, const Color(0xFF0284C7));
      case 'sks_follow_up':
        return (Icons.checklist_rtl_rounded, const Color(0xFF7C3AED));
      case 'intake_clarification':
        return (Icons.assignment_late_rounded, const Color(0xFFD97706));
      case 'reply':
        return (Icons.chat_bubble_rounded, const Color(0xFF0D9488));
      case 'call_timing':
        return (Icons.phone_in_talk_rounded, const Color(0xFF2563EB));
      default:
        return (Icons.notifications_rounded, AppColors.primaryLight);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final primaryColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    final uid =
        ref.watch(authStateProvider).value?.uid ??
        ref.watch(currentUserModelProvider).value?.uid ??
        '';
    final notificationsAsync = ref.watch(userNotificationsProvider);
    final items = notificationsAsync.value ?? const <PatientNotificationItem>[];
    final unreadCount = items.where((n) => !n.read).length;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 620,
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        margin: const EdgeInsets.fromLTRB(12, 24, 12, 16),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 10),
              child: Row(
                children: [
                  Icon(Icons.notifications_rounded, color: primaryColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Care Alerts & Updates',
                          style: AppTypography.serifHeading(
                            fontSize: 19,
                            color: textColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          unreadCount > 0
                              ? '$unreadCount unread message(s) from your care team'
                              : 'All caught up with your care team updates',
                          style: TextStyle(fontSize: 12, color: secondaryColor),
                        ),
                      ],
                    ),
                  ),
                  if (unreadCount > 0)
                    TextButton(
                      onPressed: () => _markAllRead(uid, items),
                      child: const Text('Mark all read'),
                    ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: items.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.notifications_off_outlined,
                            size: 42,
                            color: secondaryColor.withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No notifications yet',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Diet plan updates, meal feedback, and care team notes will appear here live.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: secondaryColor,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(14),
                      shrinkWrap: true,
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final item = items[idx];
                        final style = _styleForType(item.type);
                        final timeLabel = item.createdAt != null
                            ? DateFormat('d MMM, h:mm a')
                                .format(item.createdAt!)
                            : 'Just now';

                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _markRead(uid, item),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: item.read
                                  ? surfaceColor
                                  : style.$2.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: item.read
                                    ? borderColor
                                    : style.$2.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: style.$2.withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(style.$1, size: 18, color: style.$2),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          if (!item.read)
                                            Container(
                                              width: 7,
                                              height: 7,
                                              margin: const EdgeInsets.only(
                                                right: 6,
                                              ),
                                              decoration: BoxDecoration(
                                                color: style.$2,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          Expanded(
                                            child: Text(
                                              item.title,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.bold,
                                                color: textColor,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            timeLabel,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              color: secondaryColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (item.body.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          item.body,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: secondaryColor,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Dismiss',
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: secondaryColor,
                                  ),
                                  onPressed: () => _deleteItem(uid, item.id),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

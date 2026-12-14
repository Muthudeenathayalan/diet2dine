import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../controllers/help_request_controller.dart';
import '../../models/help_request_model.dart';

enum _LocalDeliveryState { sending, failed }

class _PendingRequestMessage {
  final String localId;
  final String? targetRequestId;
  final String subject;
  final String text;
  final DateTime createdAt;
  final _LocalDeliveryState state;
  final String? errorText;

  const _PendingRequestMessage({
    required this.localId,
    this.targetRequestId,
    required this.subject,
    required this.text,
    required this.createdAt,
    required this.state,
    this.errorText,
  });

  _PendingRequestMessage copyWith({
    _LocalDeliveryState? state,
    String? errorText,
  }) {
    return _PendingRequestMessage(
      localId: localId,
      targetRequestId: targetRequestId,
      subject: subject,
      text: text,
      createdAt: createdAt,
      state: state ?? this.state,
      errorText: errorText,
    );
  }
}

class UserGetHelpScreen extends ConsumerStatefulWidget {
  final String? initialPlanId;
  final String? initialMealId;
  final String? initialMealName;

  const UserGetHelpScreen({
    super.key,
    this.initialPlanId,
    this.initialMealId,
    this.initialMealName,
  });

  @override
  ConsumerState<UserGetHelpScreen> createState() => _UserGetHelpScreenState();
}

class _UserGetHelpScreenState extends ConsumerState<UserGetHelpScreen> {
  final _messageController = TextEditingController();
  final _subjectController = TextEditingController();
  final _scrollController = ScrollController();
  final List<_PendingRequestMessage> _pendingQueue = [];
  final Set<String> _markedReadIds = {};

  String? _selectedRequestId;
  bool _startingNewRequest = false;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialMealName != null &&
        widget.initialMealName!.trim().isNotEmpty) {
      _startingNewRequest = true;
      _subjectController.text = 'Question about ${widget.initialMealName}';
      _messageController.text =
          'Hello, I have a question about my ${widget.initialMealName}: ';
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _subjectController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _markReadIfNeeded(HelpRequestModel? req) {
    if (req == null) return;
    if (!req.unreadByPatient) {
      _markedReadIds.remove(req.id);
      return;
    }
    if (_markedReadIds.contains(req.id)) return;
    _markedReadIds.add(req.id);
    Future.microtask(() {
      if (!mounted) return;
      ref.read(helpRequestControllerProvider.notifier).markReadByPatient(req.id);
    });
  }

  Future<void> _sendMessage({
    required String userId,
    required String userDisplayName,
    required String userEmail,
    HelpRequestModel? activeRequest,
    _PendingRequestMessage? retryItem,
  }) async {
    if (_isSending) return;

    final rawText = retryItem != null ? retryItem.text : _messageController.text;
    final text = rawText.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your message before sending.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final targetReqId = retryItem != null
        ? retryItem.targetRequestId
        : (_startingNewRequest ? null : activeRequest?.id);
    final subjectText = retryItem != null
        ? retryItem.subject
        : (_subjectController.text.trim().isNotEmpty
              ? _subjectController.text.trim()
              : (widget.initialMealName != null
                    ? 'Question about ${widget.initialMealName}'
                    : 'Nutritionist Care Request'));

    final localId =
        retryItem?.localId ?? 'pending_${DateTime.now().microsecondsSinceEpoch}';
    final now = DateTime.now();

    if (retryItem == null) {
      _messageController.clear();
    }

    setState(() {
      _isSending = true;
      _pendingQueue.removeWhere((p) => p.localId == localId);
      _pendingQueue.add(
        _PendingRequestMessage(
          localId: localId,
          targetRequestId: targetReqId,
          subject: subjectText,
          text: text,
          createdAt: retryItem?.createdAt ?? now,
          state: _LocalDeliveryState.sending,
        ),
      );
    });
    _scrollToBottom();

    try {
      bool ok = false;
      String? createdReqId;
      if (targetReqId != null && targetReqId.isNotEmpty) {
        ok = await ref
            .read(helpRequestControllerProvider.notifier)
            .sendPatientReply(
              requestId: targetReqId,
              userId: userId,
              userName: userDisplayName,
              text: text,
            );
      } else {
        final reqId = 'req_${userId}_${DateTime.now().millisecondsSinceEpoch}';
        createdReqId = reqId;
        final newReq = HelpRequestModel(
          id: reqId,
          userId: userId,
          userName: userDisplayName,
          userEmail: userEmail,
          planId: widget.initialPlanId,
          mealId: widget.initialMealId,
          mealName: widget.initialMealName,
          subject: subjectText,
          message: text,
          status: 'open',
          createdAt: now,
          unreadByAdmin: true,
          unreadByPatient: false,
        );
        ok = await ref
            .read(helpRequestControllerProvider.notifier)
            .sendRequest(newReq);
      }

      if (!mounted) return;
      if (ok) {
        setState(() {
          _pendingQueue.removeWhere((p) => p.localId == localId);
          _startingNewRequest = false;
          _subjectController.clear();
          if (createdReqId != null) {
            _selectedRequestId = createdReqId;
          }
        });
      } else {
        setState(() {
          final idx = _pendingQueue.indexWhere((p) => p.localId == localId);
          if (idx >= 0) {
            _pendingQueue[idx] = _pendingQueue[idx].copyWith(
              state: _LocalDeliveryState.failed,
              errorText: 'Delivery failed. Tap Retry.',
            );
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        final idx = _pendingQueue.indexWhere((p) => p.localId == localId);
        if (idx >= 0) {
          _pendingQueue[idx] = _pendingQueue[idx].copyWith(
            state: _LocalDeliveryState.failed,
            errorText: 'Could not send message. Tap Retry.',
          );
        }
      });
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserModelProvider).value;
    const primaryColor = AppColors.primaryLight;
    const surfaceColor = AppColors.surfaceLight;
    const borderColor = AppColors.borderLight;
    const textColor = AppColors.textLight;
    const secondaryTextColor = AppColors.secondaryTextLight;

    if (user == null) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundLight,
        body: Center(child: CircularProgressIndicator(color: primaryColor)),
      );
    }

    final requestsAsync = ref.watch(userRequestsProvider(user.uid));
    final requests = requestsAsync.value ?? const <HelpRequestModel>[];

    HelpRequestModel? activeRequest;
    if (!_startingNewRequest && requests.isNotEmpty) {
      activeRequest = _selectedRequestId != null
          ? requests.where((r) => r.id == _selectedRequestId).firstOrNull ??
                requests.first
          : requests.first;
      _markReadIfNeeded(activeRequest);
    }

    final threadMessages = activeRequest?.effectiveThread ?? const <HelpRequestMessage>[];
    final relevantPending = _pendingQueue.where((p) {
      if (_startingNewRequest || activeRequest == null) {
        return p.targetRequestId == null;
      }
      return p.targetRequestId == activeRequest.id;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Chat with Nutritionist',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.serifHeading(
                fontSize: 19,
                color: textColor,
              ),
            ),
            const Text(
              'Direct chat with your Nutritionist & Care Team',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: secondaryTextColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: TextButton.icon(
              onPressed: () {
                setState(() {
                  _startingNewRequest = true;
                  _selectedRequestId = null;
                });
              },
              icon: const Icon(Icons.add_comment_outlined, size: 17),
              label: const Text('New Chat'),
              style: TextButton.styleFrom(
                foregroundColor: primaryColor,
                textStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: Column(
              children: [
                // Request Thread Switcher (if multiple requests exist)
                if (requests.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      border: const Border(
                        bottom: BorderSide(color: borderColor, width: 1),
                      ),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: requests.map((req) {
                          final isSelected =
                              !_startingNewRequest && activeRequest?.id == req.id;
                          final hasUnread = req.unreadByPatient;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              selected: isSelected,
                              selectedColor: primaryColor.withValues(alpha: 0.14),
                              backgroundColor: AppColors.backgroundLight,
                              side: BorderSide(
                                color: isSelected
                                    ? primaryColor
                                    : (hasUnread
                                          ? const Color(0xFF10B981)
                                          : borderColor),
                              ),
                              onSelected: (_) {
                                setState(() {
                                  _startingNewRequest = false;
                                  _selectedRequestId = req.id;
                                });
                                _markReadIfNeeded(req);
                                _scrollToBottom();
                              },
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (hasUnread) ...[
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF10B981),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Text(
                                    req.subject,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? primaryColor
                                          : textColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),

                // Active Thread Header & Status Pill
                if (activeRequest != null && !_startingNewRequest)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    color: AppColors.selectedSurfaceLight.withValues(alpha: 0.5),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                activeRequest.subject,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                              if (activeRequest.mealName != null)
                                Text(
                                  'Meal: ${activeRequest.mealName}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: secondaryTextColor,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        _buildStatusPill(activeRequest.status),
                      ],
                    ),
                  )
                else if (_startingNewRequest || requests.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    decoration: const BoxDecoration(
                      color: surfaceColor,
                      border: Border(bottom: BorderSide(color: borderColor)),
                    ),
                    child: TextField(
                      controller: _subjectController,
                      decoration: InputDecoration(
                        labelText: 'Chat Topic (Optional)',
                        hintText:
                            'e.g., Dinner portion adjustment, Ingredient swap check',
                        hintStyle: const TextStyle(fontSize: 12.5),
                        isDense: true,
                        filled: true,
                        fillColor: AppColors.backgroundLight,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),

                // Message History List
                Expanded(
                  child: requestsAsync.isLoading && requests.isEmpty
                      ? const Center(
                          child: CircularProgressIndicator(color: primaryColor),
                        )
                      : (threadMessages.isEmpty && relevantPending.isEmpty)
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(28),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: primaryColor.withValues(alpha: 0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.forum_outlined,
                                        size: 36,
                                        color: primaryColor,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      'Chat with Nutritionist',
                                      style: AppTypography.serifHeading(
                                        fontSize: 20,
                                        color: textColor,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Chat directly with your Nutritionist about meals, substitutions, timings, or symptoms. Replies appear here.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: secondaryTextColor,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              itemCount:
                                  threadMessages.length + relevantPending.length,
                              itemBuilder: (context, index) {
                                if (index < threadMessages.length) {
                                  final msg = threadMessages[index];
                                  return _buildPersistedBubble(
                                    msg: msg,
                                    primaryColor: primaryColor,
                                    surfaceColor: surfaceColor,
                                    borderColor: borderColor,
                                    textColor: textColor,
                                    secondaryTextColor: secondaryTextColor,
                                  );
                                }
                                final pending =
                                    relevantPending[index - threadMessages.length];
                                return _buildPendingBubble(
                                  pending: pending,
                                  primaryColor: primaryColor,
                                  onRetry: () => _sendMessage(
                                    userId: user.uid,
                                    userDisplayName: user.displayName,
                                    userEmail: user.email,
                                    retryItem: pending,
                                  ),
                                );
                              },
                            ),
                ),

                // Message Input Bar
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                  decoration: const BoxDecoration(
                    color: surfaceColor,
                    border: Border(
                      top: BorderSide(color: borderColor, width: 1),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          minLines: 1,
                          maxLines: 3,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendMessage(
                            userId: user.uid,
                            userDisplayName: user.displayName,
                            userEmail: user.email,
                            activeRequest: activeRequest,
                          ),
                          decoration: InputDecoration(
                            hintText: activeRequest != null && !_startingNewRequest
                                ? 'Reply to your Nutritionist...'
                                : 'Write your request to your Nutritionist...',
                            hintStyle: const TextStyle(fontSize: 13),
                            filled: true,
                            fillColor: AppColors.backgroundLight,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: const BorderSide(color: borderColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: const BorderSide(color: borderColor),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isSending
                              ? null
                              : () => _sendMessage(
                                  userId: user.uid,
                                  userDisplayName: user.displayName,
                                  userEmail: user.email,
                                  activeRequest: activeRequest,
                                ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.zero,
                            shape: const CircleBorder(),
                          ),
                          child: _isSending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, size: 20),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusPill(String status) {
    final isResolved = status == 'resolved';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isResolved
            ? const Color(0xFFDCFCE7)
            : const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isResolved ? 'Answered' : 'Open • Awaiting Reply',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: isResolved ? const Color(0xFF15803D) : const Color(0xFFB45309),
        ),
      ),
    );
  }

  Widget _buildPersistedBubble({
    required HelpRequestMessage msg,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
  }) {
    final isPatient = msg.isPatient;
    final timeStr = msg.sentAt != null
        ? DateFormat('MMM d, h:mm a').format(msg.sentAt!)
        : 'Sent';

    return Align(
      alignment: isPatient ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isPatient ? primaryColor : const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isPatient ? 18 : 4),
            bottomRight: Radius.circular(isPatient ? 4 : 18),
          ),
          border: Border.all(
            color: isPatient
                ? primaryColor
                : const Color(0xFF10B981).withValues(alpha: 0.35),
          ),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isPatient
                      ? Icons.person_rounded
                      : Icons.medical_services_rounded,
                  size: 14,
                  color: isPatient
                      ? Colors.white70
                      : const Color(0xFF047857),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    isPatient
                        ? 'You (${msg.senderName})'
                        : 'Nutritionist • ${msg.senderName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isPatient
                          ? Colors.white70
                          : const Color(0xFF047857),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  timeStr,
                  style: TextStyle(
                    fontSize: 10,
                    color: isPatient ? Colors.white60 : secondaryTextColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              msg.text,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.4,
                color: isPatient ? Colors.white : textColor,
              ),
            ),
            const SizedBox(height: 5),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.done_all_rounded,
                  size: 13,
                  color: isPatient
                      ? Colors.white70
                      : const Color(0xFF059669),
                ),
                const SizedBox(width: 4),
                Text(
                  isPatient ? 'Sent' : 'Clinical Reply',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isPatient
                        ? Colors.white70
                        : const Color(0xFF059669),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingBubble({
    required _PendingRequestMessage pending,
    required Color primaryColor,
    required VoidCallback onRetry,
  }) {
    final isFailed = pending.state == _LocalDeliveryState.failed;
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isFailed
              ? const Color(0xFFFEE2E2)
              : primaryColor.withValues(alpha: 0.72),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(4),
          ),
          border: Border.all(
            color: isFailed ? const Color(0xFFDC2626) : primaryColor,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              pending.text,
              style: TextStyle(
                fontSize: 13.5,
                color: isFailed ? const Color(0xFF7F1D1D) : Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isFailed ? Icons.error_outline_rounded : Icons.schedule_rounded,
                  size: 13,
                  color: isFailed ? const Color(0xFFB91C1C) : Colors.white70,
                ),
                const SizedBox(width: 5),
                Text(
                  isFailed ? (pending.errorText ?? 'Failed to send') : 'Sending...',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isFailed ? const Color(0xFFB91C1C) : Colors.white70,
                  ),
                ),
                if (isFailed) ...[
                  const SizedBox(width: 10),
                  InkWell(
                    onTap: onRetry,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFB91C1C),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Retry',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/diet2dine_states.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../controllers/help_request_controller.dart';
import '../../models/help_request_model.dart';

class UserGetHelpScreen extends ConsumerStatefulWidget {
  final String? initialMealId;
  final String? initialMealName;
  final String? initialPlanId;

  const UserGetHelpScreen({
    super.key,
    this.initialMealId,
    this.initialMealName,
    this.initialPlanId,
  });

  @override
  ConsumerState<UserGetHelpScreen> createState() => _UserGetHelpScreenState();
}

class _UserGetHelpScreenState extends ConsumerState<UserGetHelpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();
  String? _selectedMealContext;
  bool _showNewQuestionForm = false;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialMealName != null) {
      _showNewQuestionForm = true;
      _selectedMealContext = widget.initialMealName;
      _messageController.text =
          'Hello Dr. Ananya, I would like to ask about an adjustment or question regarding my ${widget.initialMealName}: ';
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submitQuestion(
    String userId,
    String userDisplayName,
    String userEmail,
  ) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSending = true);

    try {
      final reqId = 'req_${DateTime.now().millisecondsSinceEpoch}';
      final newReq = HelpRequestModel(
        id: reqId,
        userId: userId,
        userName: userDisplayName,
        userEmail: userEmail,
        planId: widget.initialPlanId,
        mealId: widget.initialMealId,
        mealName:
            _selectedMealContext ??
            widget.initialMealName ??
            'General Nutrition',
        subject: _selectedMealContext != null
            ? 'Question about $_selectedMealContext'
            : 'Care Question',
        message: _messageController.text.trim(),
        status: 'open',
        createdAt: DateTime.now(),
      );

      final ok = await ref
          .read(helpRequestControllerProvider.notifier)
          .sendRequest(newReq);
      if (mounted && ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Your message was sent to Dr. Ananya. You will see her reply here.',
            ),
            backgroundColor: AppColors.primary,
          ),
        );
        setState(() {
          _showNewQuestionForm = false;
          _messageController.clear();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sending message: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserModelProvider).value;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final primaryColor = isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryTextLight;

    if (user == null) {
      return Scaffold(
        backgroundColor: isDark
            ? AppColors.backgroundDark
            : AppColors.backgroundLight,
        body: Center(child: CircularProgressIndicator(color: primaryColor)),
      );
    }

    final requestsAsync = ref.watch(userRequestsProvider(user.uid));

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'Get Help & Ask Dietitian',
          style: AppTypography.serifHeading(fontSize: 22, color: textColor),
        ),
        actions: [
          if (!_showNewQuestionForm)
            TextButton.icon(
              onPressed: () => setState(() => _showNewQuestionForm = true),
              icon: Icon(
                Icons.add_comment_rounded,
                size: 20,
                color: primaryColor,
              ),
              label: Text(
                'Ask Question',
                style: AppTypography.button(
                  fontSize: 14,
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // New Question Form
                  if (_showNewQuestionForm) ...[
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: primaryColor, width: 1.5),
                        boxShadow: AppColors.cardShadow,
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Ask Dr. Ananya',
                                  style: AppTypography.serifHeading(
                                    fontSize: 20,
                                    color: textColor,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close_rounded),
                                  tooltip: 'Cancel',
                                  onPressed: () => setState(
                                    () => _showNewQuestionForm = false,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Ask about portion sizes, ingredient substitutes, digestion, or recipe prep.',
                              style: AppTypography.body(
                                fontSize: 14,
                                color: secondaryTextColor,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Meal Context Tag
                            if (_selectedMealContext != null) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.selectedSurfaceDark
                                      : AppColors.selectedSurfaceLight,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.restaurant_rounded,
                                      size: 16,
                                      color: primaryColor,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Regarding: $_selectedMealContext',
                                      style: AppTypography.caption(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: primaryColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],

                            // Message Input
                            TextFormField(
                              controller: _messageController,
                              maxLines: 4,
                              validator: (val) =>
                                  (val == null || val.trim().isEmpty)
                                  ? 'Please type your question.'
                                  : null,
                              decoration: const InputDecoration(
                                hintText:
                                    'Write your question or request here...',
                              ),
                            ),
                            const SizedBox(height: 18),

                            SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: _isSending
                                    ? null
                                    : () => _submitQuestion(
                                        user.uid,
                                        user.displayName,
                                        user.email,
                                      ),
                                child: _isSending
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        'Send Message to Dietitian',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Persisted Conversation Messages
                  Text(
                    'Conversation History',
                    style: AppTypography.serifHeading(
                      fontSize: 20,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Direct, private responses from your assigned clinical dietitian.',
                    style: AppTypography.body(
                      fontSize: 14,
                      color: secondaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 16),

                  requestsAsync.when(
                    loading: () => const Diet2DineLoadingState(
                      message: 'Loading conversation...',
                    ),
                    error: (err, _) => Diet2DineErrorState(
                      message: 'Could not load messages: $err',
                      onRetry: () =>
                          ref.invalidate(userRequestsProvider(user.uid)),
                    ),
                    data: (requests) {
                      if (requests.isEmpty) {
                        return Diet2DineEmptyState(
                          icon: Icons.chat_bubble_outline_rounded,
                          title: 'No Questions Yet',
                          message:
                              'Have a question about what was served on your plate or need a culinary change? Tap "Ask Question" to message Dr. Ananya.',
                          actionLabel: 'Ask Dr. Ananya',
                          onAction: () =>
                              setState(() => _showNewQuestionForm = true),
                        );
                      }

                      return Column(
                        children: requests.map((req) {
                          final isReplied =
                              req.adminResponse != null &&
                              req.adminResponse!.isNotEmpty;
                          final dateStr = DateFormat(
                            'MMM d, h:mm a',
                          ).format(req.createdAt ?? DateTime.now());

                          return Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: surfaceColor,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: isReplied
                                    ? primaryColor.withValues(alpha: 0.4)
                                    : borderColor,
                                width: 1.2,
                              ),
                              boxShadow: AppColors.cardShadow,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Question Header & Status
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.help_outline_rounded,
                                          size: 18,
                                          color: primaryColor,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          req.mealName ?? 'Nutrition Question',
                                          style: AppTypography.title(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: textColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isReplied
                                            ? (isDark
                                                  ? AppColors
                                                        .selectedSurfaceDark
                                                  : AppColors
                                                        .selectedSurfaceLight)
                                            : AppColors.amber.withValues(
                                                alpha: 0.15,
                                              ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        isReplied ? 'Replied' : 'Pending',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: isReplied
                                              ? primaryColor
                                              : AppColors.amber,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),

                                // User message
                                Text(
                                  req.message,
                                  style: AppTypography.body(
                                    fontSize: 15,
                                    color: textColor,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Sent $dateStr',
                                  style: AppTypography.caption(
                                    fontSize: 12,
                                    color: secondaryTextColor,
                                  ),
                                ),

                                // Dietitian Reply Box
                                if (isReplied) ...[
                                  const SizedBox(height: 14),
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? AppColors.selectedSurfaceDark
                                          : AppColors.selectedSurfaceLight,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: primaryColor.withValues(
                                          alpha: 0.4,
                                        ),
                                        width: 1.2,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.spa_rounded,
                                              color: primaryColor,
                                              size: 18,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                user.assignedAdminName ??
                                                    'Assigned Dietitian',
                                                style: AppTypography.title(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                  color: primaryColor,
                                                ),
                                              ),
                                            ),
                                            if (req.unreadByPatient)
                                              TextButton(
                                                onPressed: () => ref
                                                    .read(
                                                      helpRequestRepositoryProvider,
                                                    )
                                                    .markReadByPatient(req.id),
                                                child: const Text(
                                                  'Mark Read',
                                                  style: TextStyle(fontSize: 12),
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          req.adminResponse!,
                                          style: AppTypography.body(
                                            fontSize: 15,
                                            color: textColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

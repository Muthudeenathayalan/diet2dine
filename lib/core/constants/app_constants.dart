class AppConstants {
  static const String appName = 'diet2dine';
  static const String tagline = 'A little care, every day.';
  static const String defaultTimezone = 'Asia/Kolkata';

  // Roles
  static const String roleUser = 'user';
  static const String rolePatient = 'patient';
  static const String roleDietitian = 'dietitian';
  static const String roleSuperAdmin = 'super_admin';
  static const String roleAdmin = 'admin'; // Legacy alias for super_admin

  static const List<String> staffRoles = [
    roleSuperAdmin,
    roleDietitian,
    roleAdmin,
  ];

  // Submission Statuses
  static const String submissionDraft = 'draft';
  static const String submissionSubmitted = 'submitted';
  static const String submissionNeedsInfo = 'needs-information';
  static const String submissionReviewed = 'reviewed';

  // Plan Statuses
  static const String planDraft = 'draft';
  static const String planPublished = 'published';

  // Help Request Statuses
  static const String requestOpen = 'open';
  static const String requestResolved = 'resolved';
}

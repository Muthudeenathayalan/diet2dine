import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:diet2dine/core/accessibility/accessibility_providers.dart';
import 'package:diet2dine/core/theme/app_theme.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/screens/admin_main_scaffold.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/screens/admin_patient_audit_logs_screen.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/screens/admin_user_details_screen.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:diet2dine/features/auth/presentation/screens/login_screen.dart';
import 'package:diet2dine/features/auth/presentation/screens/register_screen.dart';
import 'package:diet2dine/features/diet_plans/presentation/screens/user_diet_plan_screen.dart';
import 'package:diet2dine/features/meals/presentation/screens/user_progress_screen.dart';
import 'package:diet2dine/features/meals/presentation/screens/meal_details_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/self_food_log_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_follow_up_sks_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_profile_settings_screen.dart';
import 'package:diet2dine/features/diet_plans/models/meal_model.dart';
import 'package:diet2dine/features/questionnaires/controllers/clinical_intake_controller.dart';
import 'package:diet2dine/features/questionnaires/presentation/screens/admin_questionnaire_editor_screen.dart';
import 'package:diet2dine/features/questionnaires/presentation/screens/mandatory_intake_screen.dart';
import 'package:diet2dine/features/questionnaires/presentation/screens/questionnaire_form_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_main_scaffold.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/consult_nutritionist_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/weight_tracker_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/water_tracker_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/step_tracker_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/workouts_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/sleep_tracker_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/bgl_tracker_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/medications_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/reports_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/recipes_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/bill_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/terms_conditions_screen.dart';
import 'package:diet2dine/features/splash/presentation/screens/splash_screen.dart';
import 'package:diet2dine/features/kitchen_stories/presentation/screens/kitchen_stories_screen.dart';
import 'package:diet2dine/features/meals/presentation/screens/track_my_food_screen.dart';

class _RouteAuthSnapshot {
  final bool isAuthLoading;
  final String? uid;
  final bool isAdmin;
  final bool isSuperAdmin;
  final bool intakeCompleted;

  const _RouteAuthSnapshot({
    required this.isAuthLoading,
    required this.uid,
    required this.isAdmin,
    required this.isSuperAdmin,
    required this.intakeCompleted,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _RouteAuthSnapshot &&
          isAuthLoading == other.isAuthLoading &&
          uid == other.uid &&
          isAdmin == other.isAdmin &&
          isSuperAdmin == other.isSuperAdmin &&
          intakeCompleted == other.intakeCompleted;

  @override
  int get hashCode =>
      Object.hash(isAuthLoading, uid, isAdmin, isSuperAdmin, intakeCompleted);
}

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;
  late _RouteAuthSnapshot _lastSnapshot;

  RouterNotifier(this._ref) {
    _lastSnapshot = _computeSnapshot();
    void checkChanged([Object? previous, Object? next]) {
      final updated = _computeSnapshot();
      if (updated != _lastSnapshot) {
        _lastSnapshot = updated;
        notifyListeners();
      }
    }

    _ref.listen(currentUserModelProvider, checkChanged);
    _ref.listen(authStateProvider, checkChanged);
    _ref.listen(authTokenRoleProvider, checkChanged);
    _ref.listen(clinicalIntakeProvider, checkChanged);
  }

  _RouteAuthSnapshot _computeSnapshot() {
    final authAsync = _ref.read(authStateProvider);
    final userModelAsync = _ref.read(currentUserModelProvider);
    final uid = authAsync.value?.uid;
    final claimRoleAsync = uid != null
        ? _ref.read(authTokenRoleForUidProvider(uid))
        : _ref.read(authTokenRoleProvider);
    final isAuthLoading =
        (!authAsync.hasValue && authAsync.isLoading) ||
        (!claimRoleAsync.hasValue && claimRoleAsync.isLoading) ||
        (uid != null && !userModelAsync.hasValue && userModelAsync.isLoading);
    final userModel = userModelAsync.value;
    final intake = _ref.read(clinicalIntakeProvider);
    return _RouteAuthSnapshot(
      isAuthLoading: isAuthLoading,
      uid: uid,
      isAdmin: userModel?.isAdmin ?? false,
      isSuperAdmin: userModel?.isSuperAdmin ?? false,
      intakeCompleted: intake.isCompleted,
    );
  }
}

final routerNotifierProvider = Provider<RouterNotifier>((ref) {
  return RouterNotifier(ref);
});

final goRouterProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(routerNotifierProvider);

  return GoRouter(
    refreshListenable: notifier,
    initialLocation: '/',
    redirect: (context, state) {
      final authAsync = ref.read(authStateProvider);
      final userModelAsync = ref.read(currentUserModelProvider);
      final firebaseUser = authAsync.value;
      final claimRoleAsync = firebaseUser != null
          ? ref.read(authTokenRoleForUidProvider(firebaseUser.uid))
          : ref.read(authTokenRoleProvider);

      final isAuthLoading = (!authAsync.hasValue && authAsync.isLoading) ||
          (!claimRoleAsync.hasValue && claimRoleAsync.isLoading) ||
          (firebaseUser != null && !userModelAsync.hasValue && userModelAsync.isLoading);
      final userModel = userModelAsync.value;

      final loc = state.matchedLocation;
      final isAuthRoute =
          loc == '/login' || loc == '/register' || loc == '/forgot-password';

      if (isAuthLoading) {
        return null; // Don't redirect while determining auth state
      }

      // Bypass splash screen entirely when entering web page
      if (loc == '/splash') {
        if (firebaseUser == null) return '/login';
        final isAdmin = userModel?.isAdmin ?? false;
        if (isAdmin) return '/care/overview';
        final intake = ref.read(clinicalIntakeProvider);
        return intake.isCompleted ? '/app/today' : '/mandatory-intake';
      }

      // 1. Not signed in
      if (firebaseUser == null) {
        return isAuthRoute ? null : '/login';
      }

      // 2. Signed in but on login/register screen -> redirect to appropriate home
      final isAdmin = userModel?.isAdmin ?? false;

      if (isAuthRoute) {
        if (isAdmin) return '/care/overview';
        final intake = ref.read(clinicalIntakeProvider);
        if (!intake.isCompleted) return '/mandatory-intake';
        return '/app/today';
      }

      // 3. Role enforcement: ordinary user cannot access /care, /admin, or top-level admin aliases
      final isSuperAdmin = userModel?.isSuperAdmin ?? false;
      final isRestrictedAdminRoute =
          loc.startsWith('/care') ||
          loc.startsWith('/admin') ||
          loc == '/diet-plan-builder' ||
          loc == '/clinical-recipes';
      if (isRestrictedAdminRoute && !isAdmin) {
        return '/app/today';
      }
      if (loc.startsWith('/care/dietitians') && !isSuperAdmin) {
        return '/care/overview';
      }

      // 2b. Mandatory clinical intake enforcement on first-time login
      if (!isAdmin &&
          loc != '/mandatory-intake' &&
          loc != '/splash' &&
          !isAuthRoute) {
        final intake = ref.read(clinicalIntakeProvider);
        if (!intake.isCompleted) {
          return '/mandatory-intake';
        }
      }

      // 4. Root landing redirection
      if (loc == '/') {
        return isAdmin ? '/care/overview' : '/app/today';
      }

      // 5. Backwards-compatibility aliases
      if (loc == '/today') return '/app/today';
      if (loc == '/my-plan' || loc == '/diet-plan' || loc == '/weekly-plan') {
        return '/app/plan';
      }
      if (loc == '/help') return '/app/help';
      if (loc == '/progress') return '/app/progress';
      if (loc == '/my-details') return '/app/details';
      if (loc == '/profile') return '/app/settings';
      if (loc == '/admin') return '/care/overview';
      if (loc == '/admin/users') return '/care/users';
      if (loc == '/admin/questionnaires') return '/care/questions';
      if (loc == '/admin/requests') return '/care/requests';
      if (loc == '/clinical-recipes') return '/care/foods';
      if (loc == '/diet-plan-builder') return '/care/plan-builder';
      if (loc == '/admin/food-library') return '/care/foods';
      if (loc == '/admin/plan-builder') return '/care/plan-builder';
      if (loc == '/admin/plan-editor') return '/care/plan-builder';

      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const _RouterStartupLoadingScreen(),
      ),
      // Splash Screen Route
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),

      // Kitchen Stories Care Journey Route
      GoRoute(
        path: '/kitchen-stories',
        builder: (context, state) => const KitchenStoriesScreen(),
      ),

      // Track My Food Route (Combinations & Auto-Swipe)
      GoRoute(
        path: '/track-food',
        builder: (context, state) {
          final category = state.uri.queryParameters['category'];
          return TrackMyFoodScreen(initialCategory: category);
        },
      ),
      GoRoute(
        path: '/app/track-food',
        pageBuilder: (context, state) {
          final category = state.uri.queryParameters['category'];
          return _mildTransitionPage(
            state,
            TrackMyFoodScreen(initialCategory: category),
          );
        },
      ),

      // Authentication Routes
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),

      // Standard Focus Plate User Routes
      GoRoute(
        path: '/app/today',
        builder: (context, state) => const UserMainScaffold(initialIndex: 0),
      ),
      GoRoute(
        path: '/app/plan',
        builder: (context, state) => const UserMainScaffold(initialIndex: 1),
      ),
      GoRoute(
        path: '/app/meals/:date/:slotId',
        builder: (context, state) {
          final rawSlot = state.pathParameters['slotId'] ?? '';
          final slotId = rawSlot.isNotEmpty ? rawSlot : 'breakfast';
          final meal = state.extra is MealModel
              ? state.extra as MealModel
              : MealModel(
                  mealId: slotId,
                  name: 'Prescribed ${slotId[0].toUpperCase()}${slotId.length > 1 ? slotId.substring(1) : ''} Plate',
                  mealType: slotId,
                  time: '08:30 AM',
                  portion: '1 plate',
                  description: 'Prescribed balanced clinical nutrition plate.',
                );
          return MealDetailsScreen(meal: meal);
        },
      ),
      GoRoute(
        path: '/app/progress',
        builder: (context, state) => const UserMainScaffold(initialIndex: 2),
      ),
      GoRoute(
        path: '/app/care',
        builder: (context, state) => const UserMainScaffold(initialIndex: 3),
      ),
      GoRoute(
        path: '/app/help',
        builder: (context, state) => const UserMainScaffold(initialIndex: 4),
      ),
      GoRoute(
        path: '/app/details',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const UserProfileSettingsScreen()),
      ),
      GoRoute(
        path: '/app/settings',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const UserProfileSettingsScreen()),
      ),

      // Standard Focus Plate Dietitian / Care Routes (Lavender Serenity Theme)
      GoRoute(
        path: '/care/overview',
        builder: (context, state) => _wrapAdminPortal(const AdminMainScaffold(initialIndex: 0)),
      ),
      GoRoute(
        path: '/care/users',
        builder: (context, state) => _wrapAdminPortal(const AdminMainScaffold(initialIndex: 1)),
      ),
      GoRoute(
        path: '/care/users/:uid/records',
        builder: (context, state) {
          final uid = state.pathParameters['uid']!;
          return _wrapAdminPortal(AdminUserDetailsScreen(userId: uid));
        },
      ),
      GoRoute(
        path: '/care/questions',
        builder: (context, state) => _wrapAdminPortal(const AdminQuestionnaireEditorScreen()),
      ),
      GoRoute(
        path: '/care/logs',
        builder: (context, state) => _wrapAdminPortal(
          AdminPatientAuditLogsScreen(
            initialUserId: state.uri.queryParameters['userId'],
          ),
        ),
      ),
      GoRoute(
        path: '/admin/logs',
        builder: (context, state) => _wrapAdminPortal(
          AdminPatientAuditLogsScreen(
            initialUserId: state.uri.queryParameters['userId'],
          ),
        ),
      ),
      GoRoute(
        path: '/care/foods',
        builder: (context, state) =>
            _wrapAdminPortal(const AdminMainScaffold(initialSection: 'foods')),
      ),
      GoRoute(
        path: '/admin/food-library',
        builder: (context, state) =>
            _wrapAdminPortal(const AdminMainScaffold(initialSection: 'foods')),
      ),
      GoRoute(
        path: '/clinical-recipes',
        builder: (context, state) =>
            _wrapAdminPortal(const AdminMainScaffold(initialSection: 'foods')),
      ),
      GoRoute(
        path: '/care/plan-builder',
        builder: (context, state) =>
            _wrapAdminPortal(const AdminMainScaffold(initialSection: 'plan-builder')),
      ),
      GoRoute(
        path: '/admin/plan-builder',
        builder: (context, state) =>
            _wrapAdminPortal(const AdminMainScaffold(initialSection: 'plan-builder')),
      ),
      GoRoute(
        path: '/diet-plan-builder',
        builder: (context, state) =>
            _wrapAdminPortal(const AdminMainScaffold(initialSection: 'plan-builder')),
      ),
      GoRoute(
        path: '/admin/plan-editor',
        builder: (context, state) =>
            _wrapAdminPortal(const AdminMainScaffold(initialSection: 'plan-builder')),
      ),
      GoRoute(
        path: '/care/users/:uid/plan',
        builder: (context, state) {
          final uid = state.pathParameters['uid']!;
          final userName = state.uri.queryParameters['name'] ?? 'Patient';
          return _wrapAdminPortal(
            AdminMainScaffold(
              initialSection: 'plan-builder',
              initialPatientId: uid,
              initialPatientName: userName,
            ),
          );
        },
      ),
      GoRoute(
        path: '/care/dietitians',
        builder: (context, state) =>
            _wrapAdminPortal(const AdminMainScaffold(initialSection: 'dietitians')),
      ),
      GoRoute(
        path: '/care/requests',
        builder: (context, state) =>
            _wrapAdminPortal(const AdminMainScaffold(initialSection: 'requests')),
      ),
      GoRoute(
        path: '/care/reports-billing',
        builder: (context, state) =>
            _wrapAdminPortal(const AdminMainScaffold(initialSection: 'reports-billing')),
      ),

      // Legacy & Aliased Routes for Backwards Compatibility
      GoRoute(
        path: '/today',
        builder: (context, state) => const UserMainScaffold(initialIndex: 0),
      ),
      GoRoute(
        path: '/my-plan',
        builder: (context, state) => const UserMainScaffold(initialIndex: 1),
      ),
      GoRoute(
        path: '/diet-plan',
        builder: (context, state) => const UserMainScaffold(initialIndex: 1),
      ),
      GoRoute(
        path: '/help',
        builder: (context, state) => const UserMainScaffold(initialIndex: 4),
      ),
      GoRoute(
        path: '/profile',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const UserProfileSettingsScreen()),
      ),
      GoRoute(
        path: '/my-details',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const UserProfileSettingsScreen()),
      ),
      GoRoute(
        path: '/progress',
        builder: (context, state) => const UserProgressScreen(),
      ),
      GoRoute(
        path: '/weekly-plan',
        builder: (context, state) => const UserDietPlanScreen(),
      ),
      GoRoute(
        path: '/meal-details',
        builder: (context, state) {
          final meal = state.extra is MealModel
              ? state.extra as MealModel
              : const MealModel(
                  mealId: 'breakfast',
                  name: 'Prescribed Clinical Meal',
                  mealType: 'breakfast',
                  time: '08:30 AM',
                  portion: '1 plate',
                  description: 'Prescribed balanced clinical nutrition plate.',
                );
          return MealDetailsScreen(meal: meal);
        },
      ),
      GoRoute(
        path: '/mandatory-intake',
        builder: (context, state) {
          final mode = state.uri.queryParameters['mode'];
          return MandatoryIntakeScreen(isEditing: mode == 'edit');
        },
      ),
      GoRoute(
        path: '/intake/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? 'intake_v1';
          return QuestionnaireFormScreen(questionnaireId: id);
        },
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => _wrapAdminPortal(const AdminMainScaffold(initialIndex: 0)),
      ),
      GoRoute(
        path: '/admin/users',
        builder: (context, state) => _wrapAdminPortal(const AdminMainScaffold(initialIndex: 1)),
      ),
      GoRoute(
        path: '/admin/user/:userId',
        builder: (context, state) {
          final userId = state.pathParameters['userId']!;
          return _wrapAdminPortal(AdminUserDetailsScreen(userId: userId));
        },
      ),
      GoRoute(
        path: '/admin/questionnaire-editor',
        builder: (context, state) => _wrapAdminPortal(const AdminQuestionnaireEditorScreen()),
      ),
      GoRoute(
        path: '/admin/requests',
        builder: (context, state) =>
            _wrapAdminPortal(const AdminMainScaffold(initialSection: 'requests')),
      ),
      GoRoute(
        path: '/consult-nutritionist',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const ConsultNutritionistScreen()),
      ),
      GoRoute(
        path: '/consult',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const ConsultNutritionistScreen()),
      ),
      GoRoute(
        path: '/follow-up-sks',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const UserFollowUpSksScreen()),
      ),
      GoRoute(
        path: '/weight',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const WeightTrackerScreen()),
      ),
      GoRoute(
        path: '/water',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const WaterTrackerScreen()),
      ),
      GoRoute(
        path: '/steps',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const StepTrackerScreen()),
      ),
      GoRoute(
        path: '/workouts',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const WorkoutsScreen()),
      ),
      GoRoute(
        path: '/sleep',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const SleepTrackerScreen()),
      ),
      GoRoute(
        path: '/bgl',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const BglTrackerScreen()),
      ),
      GoRoute(
        path: '/medications',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const MedicationsScreen()),
      ),
      GoRoute(
        path: '/reports',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const ReportsScreen()),
      ),
      GoRoute(
        path: '/recipes',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const RecipesScreen()),
      ),
      GoRoute(
        path: '/bill',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const BillScreen()),
      ),
      GoRoute(
        path: '/self-food-log',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const SelfFoodLogScreen()),
      ),
      GoRoute(
        path: '/terms',
        pageBuilder: (context, state) =>
            _mildTransitionPage(state, const TermsConditionsScreen()),
      ),
      GoRoute(
        path: '/admin/plan-editor/:userId',
        builder: (context, state) {
          final userId = state.pathParameters['userId']!;
          final userName = state.uri.queryParameters['name'] ?? 'Patient';
          return _wrapAdminPortal(
            AdminMainScaffold(
              initialSection: 'plan-builder',
              initialPatientId: userId,
              initialPatientName: userName,
            ),
          );
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.explore_off_rounded, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              Text(
                'Page not found',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => context.go('/splash'),
                child: const Text('Return to Home'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
});

class _RouterStartupLoadingScreen extends StatelessWidget {
  const _RouterStartupLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}

Widget _wrapAdminPortal(Widget child) {
  return Consumer(
    builder: (context, ref, _) {
      final fontScale = ref.watch(accessibilityProvider).fontScaleMultiplier;
      return Theme(
        data: AppTheme.adminPortalTheme(fontScale: fontScale),
        child: child,
      );
    },
  );
}

Page<void> _mildTransitionPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 210),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.025),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

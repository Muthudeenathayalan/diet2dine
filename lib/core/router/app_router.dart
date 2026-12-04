import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nourish/features/admin_dashboard/presentation/screens/admin_main_scaffold.dart';
import 'package:nourish/features/admin_dashboard/presentation/screens/admin_user_details_screen.dart';
import 'package:nourish/features/auth/controllers/auth_controller.dart';
import 'package:nourish/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:nourish/features/auth/presentation/screens/login_screen.dart';
import 'package:nourish/features/auth/presentation/screens/register_screen.dart';
import 'package:nourish/features/diet_plans/presentation/screens/admin_diet_plan_editor_screen.dart';
import 'package:nourish/features/diet_plans/presentation/screens/user_diet_plan_screen.dart';
import 'package:nourish/features/meals/presentation/screens/user_progress_screen.dart';
import 'package:nourish/features/meals/presentation/screens/meal_details_screen.dart';
import 'package:nourish/features/user_dashboard/presentation/screens/user_details_screen.dart';
import 'package:nourish/features/user_dashboard/presentation/screens/user_follow_up_sks_screen.dart';
import 'package:nourish/features/user_dashboard/presentation/screens/user_profile_settings_screen.dart';
import 'package:nourish/features/diet_plans/models/meal_model.dart';
import 'package:nourish/features/questionnaires/controllers/clinical_intake_controller.dart';
import 'package:nourish/features/questionnaires/presentation/screens/admin_questionnaire_editor_screen.dart';
import 'package:nourish/features/questionnaires/presentation/screens/mandatory_intake_screen.dart';
import 'package:nourish/features/questionnaires/presentation/screens/questionnaire_form_screen.dart';
import 'package:nourish/features/user_dashboard/presentation/screens/user_main_scaffold.dart';
import 'package:nourish/features/health_trackers/presentation/screens/consult_nutritionist_screen.dart';
import 'package:nourish/features/health_trackers/presentation/screens/weight_tracker_screen.dart';
import 'package:nourish/features/health_trackers/presentation/screens/water_tracker_screen.dart';
import 'package:nourish/features/health_trackers/presentation/screens/step_tracker_screen.dart';
import 'package:nourish/features/health_trackers/presentation/screens/workouts_screen.dart';
import 'package:nourish/features/health_trackers/presentation/screens/sleep_tracker_screen.dart';
import 'package:nourish/features/health_trackers/presentation/screens/bgl_tracker_screen.dart';
import 'package:nourish/features/health_trackers/presentation/screens/medications_screen.dart';
import 'package:nourish/features/health_trackers/presentation/screens/reports_screen.dart';
import 'package:nourish/features/health_trackers/presentation/screens/recipes_screen.dart';
import 'package:nourish/features/health_trackers/presentation/screens/bill_screen.dart';
import 'package:nourish/features/health_trackers/presentation/screens/terms_conditions_screen.dart';
import 'package:nourish/features/splash/presentation/screens/splash_screen.dart';
import 'package:nourish/features/kitchen_stories/presentation/screens/kitchen_stories_screen.dart';
import 'package:nourish/features/meals/presentation/screens/track_my_food_screen.dart';

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  RouterNotifier(this._ref) {
    _ref.listen(
      currentUserModelProvider,
      (previous, next) => notifyListeners(),
    );
    _ref.listen(authStateProvider, (previous, next) => notifyListeners());
    _ref.listen(authTokenRoleProvider, (previous, next) => notifyListeners());
    _ref.listen(clinicalIntakeProvider, (previous, next) => notifyListeners());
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
      final claimRoleAsync = ref.read(authTokenRoleProvider);

      final isAuthLoading = authAsync.isLoading ||
          claimRoleAsync.isLoading ||
          (authAsync.value != null && userModelAsync.isLoading);
      final firebaseUser = authAsync.value;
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
        return isAdmin ? '/care/overview' : '/app/today';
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

      // 3. Role enforcement: ordinary user cannot access /care or /admin
      final isSuperAdmin = userModel?.isSuperAdmin ?? false;
      if ((loc.startsWith('/care') || loc.startsWith('/admin')) && !isAdmin) {
        return '/app/today';
      }
      if (loc.startsWith('/care/dietitians') && !isSuperAdmin) {
        return '/care/overview';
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
        builder: (context, state) {
          final category = state.uri.queryParameters['category'];
          return TrackMyFoodScreen(initialCategory: category);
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
          final slotId = state.pathParameters['slotId'] ?? 'breakfast';
          final meal = (state.extra as MealModel?) ??
              MealModel(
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
        path: '/app/help',
        builder: (context, state) => const UserMainScaffold(initialIndex: 3),
      ),
      GoRoute(
        path: '/app/details',
        builder: (context, state) => const UserDetailsScreen(),
      ),
      GoRoute(
        path: '/app/settings',
        builder: (context, state) => const UserProfileSettingsScreen(),
      ),

      // Standard Focus Plate Dietitian / Care Routes
      GoRoute(
        path: '/care/overview',
        builder: (context, state) => const AdminMainScaffold(initialIndex: 0),
      ),
      GoRoute(
        path: '/care/users',
        builder: (context, state) => const AdminMainScaffold(initialIndex: 1),
      ),
      GoRoute(
        path: '/care/users/:uid/records',
        builder: (context, state) {
          final uid = state.pathParameters['uid']!;
          return AdminUserDetailsScreen(userId: uid);
        },
      ),
      GoRoute(
        path: '/care/questions',
        builder: (context, state) => const AdminQuestionnaireEditorScreen(),
      ),
      GoRoute(
        path: '/care/logs',
        builder: (context, state) => const AdminMainScaffold(initialIndex: 1),
      ),
      GoRoute(
        path: '/admin/logs',
        builder: (context, state) => const AdminMainScaffold(initialIndex: 1),
      ),
      GoRoute(
        path: '/care/foods',
        builder: (context, state) =>
            const AdminMainScaffold(initialSection: 'foods'),
      ),
      GoRoute(
        path: '/admin/food-library',
        builder: (context, state) =>
            const AdminMainScaffold(initialSection: 'foods'),
      ),
      GoRoute(
        path: '/clinical-recipes',
        builder: (context, state) =>
            const AdminMainScaffold(initialSection: 'foods'),
      ),
      GoRoute(
        path: '/care/plan-builder',
        builder: (context, state) =>
            const AdminMainScaffold(initialSection: 'plan-builder'),
      ),
      GoRoute(
        path: '/admin/plan-builder',
        builder: (context, state) =>
            const AdminMainScaffold(initialSection: 'plan-builder'),
      ),
      GoRoute(
        path: '/diet-plan-builder',
        builder: (context, state) =>
            const AdminMainScaffold(initialSection: 'plan-builder'),
      ),
      GoRoute(
        path: '/admin/plan-editor',
        builder: (context, state) =>
            const AdminMainScaffold(initialSection: 'plan-builder'),
      ),
      GoRoute(
        path: '/care/users/:uid/plan',
        builder: (context, state) {
          final uid = state.pathParameters['uid']!;
          final userName = state.uri.queryParameters['name'] ?? 'Patient';
          final existingPlanId = state.uri.queryParameters['planId'];
          return AdminDietPlanEditorScreen(
            targetUserId: uid,
            targetUserName: userName,
            existingPlanId: existingPlanId,
          );
        },
      ),
      GoRoute(
        path: '/care/dietitians',
        builder: (context, state) =>
            const AdminMainScaffold(initialSection: 'dietitians'),
      ),
      GoRoute(
        path: '/care/requests',
        builder: (context, state) =>
            const AdminMainScaffold(initialSection: 'requests'),
      ),
      GoRoute(
        path: '/care/reports-billing',
        builder: (context, state) =>
            const AdminMainScaffold(initialSection: 'reports-billing'),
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
        builder: (context, state) => const UserMainScaffold(initialIndex: 3),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const UserProfileSettingsScreen(),
      ),
      GoRoute(
        path: '/my-details',
        builder: (context, state) => const UserDetailsScreen(),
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
          final meal = (state.extra as MealModel?) ??
              const MealModel(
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
        builder: (context, state) => const AdminMainScaffold(initialIndex: 0),
      ),
      GoRoute(
        path: '/admin/users',
        builder: (context, state) => const AdminMainScaffold(initialIndex: 1),
      ),
      GoRoute(
        path: '/admin/user/:userId',
        builder: (context, state) {
          final userId = state.pathParameters['userId']!;
          return AdminUserDetailsScreen(userId: userId);
        },
      ),
      GoRoute(
        path: '/admin/questionnaires',
        builder: (context, state) => const AdminMainScaffold(initialIndex: 2),
      ),
      GoRoute(
        path: '/admin/questionnaire-editor',
        builder: (context, state) => const AdminQuestionnaireEditorScreen(),
      ),
      GoRoute(
        path: '/admin/requests',
        builder: (context, state) =>
            const AdminMainScaffold(initialSection: 'requests'),
      ),
      GoRoute(
        path: '/consult-nutritionist',
        builder: (context, state) => const ConsultNutritionistScreen(),
      ),
      GoRoute(
        path: '/consult',
        builder: (context, state) => const ConsultNutritionistScreen(),
      ),
      GoRoute(
        path: '/follow-up-sks',
        builder: (context, state) => const UserFollowUpSksScreen(),
      ),
      GoRoute(
        path: '/weight',
        builder: (context, state) => const WeightTrackerScreen(),
      ),
      GoRoute(
        path: '/water',
        builder: (context, state) => const WaterTrackerScreen(),
      ),
      GoRoute(
        path: '/steps',
        builder: (context, state) => const StepTrackerScreen(),
      ),
      GoRoute(
        path: '/workouts',
        builder: (context, state) => const WorkoutsScreen(),
      ),
      GoRoute(
        path: '/sleep',
        builder: (context, state) => const SleepTrackerScreen(),
      ),
      GoRoute(
        path: '/bgl',
        builder: (context, state) => const BglTrackerScreen(),
      ),
      GoRoute(
        path: '/medications',
        builder: (context, state) => const MedicationsScreen(),
      ),
      GoRoute(
        path: '/reports',
        builder: (context, state) => const ReportsScreen(),
      ),
      GoRoute(
        path: '/recipes',
        builder: (context, state) => const RecipesScreen(),
      ),
      GoRoute(path: '/bill', builder: (context, state) => const BillScreen()),
      GoRoute(
        path: '/terms',
        builder: (context, state) => const TermsConditionsScreen(),
      ),
      GoRoute(
        path: '/admin/plan-editor/:userId',
        builder: (context, state) {
          final userId = state.pathParameters['userId']!;
          final userName = state.uri.queryParameters['name'] ?? 'Patient';
          final existingPlanId = state.uri.queryParameters['planId'];
          return AdminDietPlanEditorScreen(
            targetUserId: userId,
            targetUserName: userName,
            existingPlanId: existingPlanId,
          );
        },
      ),
    ],
  );
});

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/screens/admin_users_screen.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';
import 'package:diet2dine/features/diet_plans/data/food_image_catalog.dart';
import 'package:diet2dine/features/diet_plans/models/meal_combo_models.dart';
import 'package:diet2dine/features/diet_plans/models/meal_combo_template_model.dart';
import 'package:diet2dine/features/diet_plans/presentation/widgets/patient_combo_assignment_builder.dart';
import 'package:diet2dine/features/meals/models/food_combination_model.dart';
import 'package:diet2dine/features/meals/models/meal_tracking_date_policy.dart';
import 'package:diet2dine/features/meals/presentation/widgets/meal_confirmation_modal.dart';
import 'package:diet2dine/features/questionnaires/controllers/clinical_intake_controller.dart';
import 'package:diet2dine/features/questionnaires/models/clinical_intake_profile.dart';
import 'package:diet2dine/features/questionnaires/presentation/screens/mandatory_intake_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_details_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_profile_settings_screen.dart';

void main() {
  final samplePatient = UserModel(
    uid: 'p_phase10_1',
    email: 'kavya.patient@diet2dine.app',
    displayName: 'Kavya Ramesh',
    role: 'user',
    age: 31,
    hasActivePlan: true,
    status: 'approved',
  );

  final sampleAdmin = UserModel(
    uid: 'sa_phase10',
    email: 'admin@diet2dine.app',
    displayName: 'Dr. Ananya Admin',
    role: 'super_admin',
  );

  group('Phase 10 Verification: Images, Dates, Approvals, Deletion & Plan Export', () {
    test('FoodImageCatalog resolves distinct culinary assets and snapshot retains item images', () {
      final idliImg = FoodImageCatalog.resolve(foodId: 'std_idli', foodName: 'Steamed Idli');
      final sambarImg = FoodImageCatalog.resolve(foodId: 'std_sambar', foodName: 'Vegetable Sambar');
      final chutneyImg =
          FoodImageCatalog.resolve(foodId: 'std_chutney', foodName: 'Coconut Chutney');
      final dosaImg = FoodImageCatalog.resolve(foodName: 'Crispy Pesarattu Dosa');
      final eggImg = FoodImageCatalog.resolve(foodName: 'Boiled Egg Whites');
      final almondsImg = FoodImageCatalog.resolve(foodName: 'Soaked Almonds');

      expect(idliImg, 'assets/images/idli.jpg');
      expect(sambarImg, 'assets/images/foods/sambar.jpg');
      expect(chutneyImg, 'assets/images/foods/coconut_chutney.jpg');
      expect(dosaImg, 'assets/images/foods/dosa.jpg');
      expect(eggImg, 'assets/images/foods/boiled_egg.jpg');
      expect(almondsImg, 'assets/images/foods/almonds_nuts.jpg');
      expect({idliImg, sambarImg, chutneyImg, dosaImg, eggImg, almondsImg}.length, 6);

      const template = MealComboTemplateModel(
        templateId: 'bf_south_indian',
        name: 'South Indian Breakfast',
        category: 'breakfast',
        foodItems: [
          MealComboFoodItem(
            itemId: 'i1',
            foodId: 'std_idli',
            name: 'Steamed Idli',
            quantity: 2,
            unit: 'pieces',
            calories: 140,
            proteinGrams: 4,
            carbsGrams: 28,
            fatsGrams: 1,
          ),
          MealComboFoodItem(
            itemId: 'i2',
            foodId: 'std_sambar',
            name: 'Sambar',
            quantity: 150,
            unit: 'ml',
            calories: 90,
            proteinGrams: 3.5,
            carbsGrams: 14,
            fatsGrams: 2,
          ),
          MealComboFoodItem(
            itemId: 'i3',
            foodId: 'std_chutney',
            name: 'Coconut Chutney',
            quantity: 2,
            unit: 'tablespoons',
            calories: 90,
            proteinGrams: 1.5,
            carbsGrams: 5,
            fatsGrams: 7,
          ),
        ],
      );

      final snapshot = template.toMealModelSnapshot();
      expect(snapshot.foodItems[0].imageUrl, 'assets/images/idli.jpg');
      expect(snapshot.foodItems[1].imageUrl, 'assets/images/foods/sambar.jpg');
      expect(snapshot.foodItems[2].imageUrl, 'assets/images/foods/coconut_chutney.jpg');
    });

    test('MealTrackingDatePolicy allows Today and <=30d past, locks Future and >30d past', () {
      final today = DateTime(2026, 12, 5);
      final past15 = DateTime(2026, 11, 20);
      final past30 = DateTime(2026, 11, 5);
      final past31 = DateTime(2026, 11, 4);
      final future = DateTime(2026, 12, 6);

      final todayRes = MealTrackingDatePolicy.validate(today, todayOverride: today);
      final past15Res = MealTrackingDatePolicy.validate(past15, todayOverride: today);
      final past30Res = MealTrackingDatePolicy.validate(past30, todayOverride: today);
      final past31Res = MealTrackingDatePolicy.validate(past31, todayOverride: today);
      final futureRes = MealTrackingDatePolicy.validate(future, todayOverride: today);

      expect(todayRes.canLog, isTrue);
      expect(todayRes.isToday, isTrue);
      expect(past15Res.canLog, isTrue);
      expect(past15Res.permission, MealDatePermission.editablePast);
      expect(past30Res.canLog, isTrue);
      expect(past31Res.canLog, isFalse);
      expect(past31Res.isBeyondPastLimit, isTrue);
      expect(futureRes.canLog, isFalse);
      expect(futureRes.isFuture, isTrue);
    });

    testWidgets('MealConfirmationModal enforces read-only mode on future/expired dates',
        (tester) async {
      const combo = FoodCombinationModel(
        id: 'c_bf_1',
        comboNumber: 1,
        category: 'breakfast',
        title: 'Idli & Sambar Combo',
        portion: '2 idlis + 150ml sambar',
        calories: 320,
        proteinGrams: 9,
        carbsGrams: 47,
        fatsGrams: 10,
        fibreGrams: 4,
        itemDetails: [
          ComboFoodItem(
            id: 'i1',
            name: 'Steamed Idli',
            quantity: '2',
            unit: 'pieces',
            calories: 140,
            proteinGrams: 4,
          ),
        ],
        clinicalTip: 'Steamed balanced breakfast',
        imageAsset: 'assets/images/idli.jpg',
        tags: ['Veg'],
      );

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: MealConfirmationModal(
                combo: combo,
                category: 'breakfast',
                isViewOnly: true,
                viewOnlyReason: 'Future dates are view-only and cannot be logged in advance.',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Future dates are view-only and cannot be logged in advance.'),
        findsOneWidget,
      );
      final submitBtn = tester.widget<ElevatedButton>(
        find.byType(ElevatedButton).last,
      );
      expect(submitBtn.onPressed, isNull);
    });

    testWidgets('Approved Clinical Intake removes top Edit/Submit buttons across mobile screens',
        (tester) async {
      final approvedOverride = clinicalIntakeProvider.overrideWith(
        () => _ApprovedIntakeController(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserModelProvider.overrideWithValue(AsyncValue.data(samplePatient)),
            approvedOverride,
          ],
          child: const MaterialApp(home: UserDetailsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit & Request'), findsNothing);
      expect(find.text('Approved'), findsOneWidget);
      expect(find.text('Request Admin-Controlled Correction'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('mandatory_locked_scope'),
          overrides: [
            currentUserModelProvider.overrideWithValue(AsyncValue.data(samplePatient)),
            approvedOverride,
          ],
          child: const MaterialApp(home: MandatoryIntakeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Clinical Intake Approved. Duplicate submissions are locked'),
        findsOneWidget,
      );
      await tester.tap(find.text('Continue to Step 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue to Step 3'));
      await tester.pumpAndSettle();

      expect(find.text('Approved by Nutritionist'), findsOneWidget);
      expect(find.text('Submit Clinical Intake'), findsNothing);
      expect(find.text('Submit for Nutritionist Approval'), findsNothing);
    });

    testWidgets('UserProfileSettingsScreen exposes Delete Account confirmation dialog',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserModelProvider.overrideWithValue(AsyncValue.data(samplePatient)),
            clinicalIntakeProvider.overrideWith(() => _ApprovedIntakeController()),
          ],
          child: const MaterialApp(home: UserProfileSettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final deleteFinder = find.text('Delete Account & All Data');
      await tester.scrollUntilVisible(deleteFinder, 200);
      await tester.ensureVisible(deleteFinder);
      await tester.pumpAndSettle();
      expect(deleteFinder, findsOneWidget);

      await tester.tap(deleteFinder);
      await tester.pumpAndSettle();

      expect(find.text('Delete Account Permanently?'), findsOneWidget);
      expect(find.text('Delete Everything'), findsOneWidget);
    });

    testWidgets('Admin Portal renders Delete User action and Download Plan export button',
        (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserModelProvider.overrideWithValue(AsyncValue.data(sampleAdmin)),
            allPatientsProvider.overrideWith((ref) => Stream.value([samplePatient])),
          ],
          child: const MaterialApp(home: Scaffold(body: AdminUsersScreen())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Delete User & All Data'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('plan_download_scope'),
          overrides: [
            currentUserModelProvider.overrideWithValue(AsyncValue.data(sampleAdmin)),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: PatientComboAssignmentBuilder(
                patients: [
                  {'id': samplePatient.uid, 'name': samplePatient.displayName},
                ],
                selectedUserId: samplePatient.uid,
                onPatientChanged: (_) {},
                templates: const [
                  MealComboTemplateModel(
                    templateId: 'bf_1',
                    name: 'Breakfast Combo 1',
                    category: 'breakfast',
                    foodItems: [
                      MealComboFoodItem(
                        itemId: 'i1',
                        foodId: 'std_idli',
                        name: 'Steamed Idli',
                        quantity: 2,
                        unit: 'pieces',
                        calories: 140,
                        proteinGrams: 4,
                        carbsGrams: 28,
                        fatsGrams: 1,
                      ),
                    ],
                  ),
                  MealComboTemplateModel(
                    templateId: 'ln_1',
                    name: 'Lunch Combo 1',
                    category: 'lunch',
                    foodItems: [
                      MealComboFoodItem(
                        itemId: 'i2',
                        foodId: 'std_dal',
                        name: 'Rice & Dal',
                        quantity: 200,
                        unit: 'g',
                        calories: 280,
                        proteinGrams: 10,
                        carbsGrams: 50,
                        fatsGrams: 4,
                      ),
                    ],
                  ),
                  MealComboTemplateModel(
                    templateId: 'dn_1',
                    name: 'Dinner Combo 1',
                    category: 'dinner',
                    foodItems: [
                      MealComboFoodItem(
                        itemId: 'i3',
                        foodId: 'std_chapati',
                        name: 'Soft Chapati',
                        quantity: 2,
                        unit: 'pieces',
                        calories: 210,
                        proteinGrams: 6,
                        carbsGrams: 42,
                        fatsGrams: 2,
                      ),
                    ],
                  ),
                ],
                activePublishedPlan: null,
                latestDraftPlan: null,
                startDate: DateTime(2026, 12, 5),
                durationDays: 14,
                onStartDateChanged: (_) {},
                onDurationChanged: (_) {},
                isSaving: false,
                onSaveOrPublish: ({
                  required String title,
                  required String notes,
                  required MealComboTemplateModel breakfast,
                  required MealComboTemplateModel lunch,
                  required MealComboTemplateModel dinner,
                  required Map<String, String> prescribedTimes,
                  required bool isPublish,
                  String? existingDraftId,
                }) async {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Unset categories do not appear until Admin selects a combo
      expect(find.text('Download Plan'), findsNothing);

      // Select Breakfast Combo 1 -> Daily Summary & Download Plan appear
      await tester.tap(find.text('Breakfast Combo 1'));
      await tester.pumpAndSettle();
      expect(find.text('Download Plan'), findsOneWidget);
    });
  });
}

class _ApprovedIntakeController extends ClinicalIntakeController {
  @override
  ClinicalIntakeProfile build() => const ClinicalIntakeProfile(
        userId: 'p_phase10_1',
        gender: 'Female',
        age: 31,
        heightCm: 162,
        weightKg: 60,
        primaryGoal: 'Metabolic Balance',
        dietPreference: 'Vegetarian',
        isCompleted: true,
        status: 'approved',
        hasPendingApproval: false,
      );
}

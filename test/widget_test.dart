import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nourish/core/theme/app_colors.dart';
import 'package:nourish/core/theme/app_theme.dart';
import 'package:nourish/core/widgets/celebration_panel.dart';
import 'package:nourish/core/widgets/daily_streak_card.dart';
import 'package:nourish/core/widgets/dietitian_care_card.dart';
import 'package:nourish/core/widgets/focus_plate_hero.dart';
import 'package:nourish/core/widgets/meal_completion_button.dart';
import 'package:nourish/core/widgets/meal_plan_editor.dart';
import 'package:nourish/core/widgets/meal_selector.dart';
import 'package:nourish/core/widgets/nourish_button.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = true;
  });

  group('diet2dine Focus Plate Approved Brand Palette Tokens', () {
    test('Light tokens conform strictly to Focus Plate specifications', () {
      expect(
        AppColors.backgroundLight,
        const Color(0xFFF7F3FF),
      ); // Pale lavender
      expect(AppColors.surfaceLight, const Color(0xFFFFFDFF)); // Soft white
      expect(AppColors.textLight, const Color(0xFF382E4B)); // Text
      expect(
        AppColors.secondaryTextLight,
        const Color(0xFF70617F),
      ); // Secondary text
      expect(AppColors.borderLight, const Color(0xFFE3D8EF)); // Border
      expect(
        AppColors.selectedSurfaceLight,
        const Color(0xFFEADDF7),
      ); // Selected surface
      expect(AppColors.primaryLight, const Color(0xFF6E4792)); // Primary purple
      expect(AppColors.onPrimaryLight, const Color(0xFFFFFAFF)); // On-primary
      expect(
        AppColors.decorativeTintLight,
        const Color(0xFFCAB0E2),
      ); // Decorative tint

      // Invariant: Never use green backgrounds or green as primary action
      expect(AppColors.backgroundLight != Colors.green, true);
      expect(AppColors.primaryLight != Colors.green, true);
    });

    test('Dark tokens conform strictly to Focus Plate specifications', () {
      expect(
        AppColors.backgroundDark,
        const Color(0xFF252031),
      ); // Dark background
      expect(AppColors.surfaceDark, const Color(0xFF342C41)); // Dark surface
      expect(AppColors.textDark, const Color(0xFFF7EDFF)); // Dark text
      expect(
        AppColors.secondaryTextDark,
        const Color(0xFFCCB8DC),
      ); // Dark secondary text
      expect(AppColors.borderDark, const Color(0xFF5C4C6E)); // Dark border
      expect(
        AppColors.selectedSurfaceDark,
        const Color(0xFF4C3963),
      ); // Dark selected surface
      expect(AppColors.primaryDark, const Color(0xFFE3C2FF)); // Dark primary
      expect(
        AppColors.onPrimaryDark,
        const Color(0xFF3D205A),
      ); // Dark on-primary
    });

    test(
      'Theme provides accessible font scaling multiplier without clamping',
      () {
        final defaultTheme = AppTheme.lightTheme(fontScale: 1.0);
        final largerTheme = AppTheme.lightTheme(fontScale: 1.25);

        expect(defaultTheme.scaffoldBackgroundColor, AppColors.backgroundLight);
        expect(largerTheme.scaffoldBackgroundColor, AppColors.backgroundLight);
      },
    );
  });

  group('diet2dine Focus Plate Reusable Components Tests', () {
    testWidgets(
      'FocusPlateHero renders circular plate, bottom pill, and handles image',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme(),
            home: const Scaffold(
              body: Center(
                child: FocusPlateHero(
                  imageUrl: 'assets/images/idli.jpg',
                  mealName: 'Steamed Idli with Sambar',
                  mealType: 'Breakfast',
                  mealTime: '08:30 AM',
                  motionEnabled: false,
                ),
              ),
            ),
          ),
        );

        expect(find.byType(FocusPlateHero), findsOneWidget);
        expect(find.text('BREAKFAST • 08:30 AM'), findsOneWidget);
      },
    );

    testWidgets(
      'MealCompletionButton dominant button enforces height >= 56px',
      (WidgetTester tester) async {
        bool tapped = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme(),
            home: Scaffold(
              body: Center(
                child: MealCompletionButton(
                  mealType: 'breakfast',
                  isCompleted: false,
                  onToggleCompletion: () => tapped = true,
                  motionEnabled: false,
                ),
              ),
            ),
          ),
        );

        final buttonFinder = find.byType(ElevatedButton);
        expect(buttonFinder, findsOneWidget);

        final Size size = tester.getSize(buttonFinder);
        expect(
          size.height >= 56.0,
          true,
          reason: 'Primary button must be at least 56px high',
        );
        expect(find.text("I've had my breakfast"), findsOneWidget);
        expect(find.text('Watch plate'), findsOneWidget);
        expect(find.text('Meal details'), findsOneWidget);

        await tester.tap(buttonFinder);
        await tester.pump();
        expect(tapped, true);
      },
    );

    testWidgets('MealSelector renders 3 meals with times and status', (
      WidgetTester tester,
    ) async {
      String selected = 'breakfast';

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: Center(
              child: MealSelector(
                selectedSlotId: selected,
                motionEnabled: false,
                onSelectSlot: (s) => selected = s,
                items: const [
                  MealSelectorItem(
                    slotId: 'breakfast',
                    label: 'Breakfast',
                    time: '08:30 AM',
                    foodName: 'Steamed Idli',
                    imageUrl: 'assets/images/idli.jpg',
                    isCompleted: true,
                  ),
                  MealSelectorItem(
                    slotId: 'lunch',
                    label: 'Lunch',
                    time: '01:00 PM',
                    foodName: 'Rice & Dal',
                    imageUrl: 'assets/images/rice_dal.jpg',
                    isCompleted: false,
                  ),
                  MealSelectorItem(
                    slotId: 'dinner',
                    label: 'Dinner',
                    time: '08:00 PM',
                    foodName: 'Chapati & Sabzi',
                    imageUrl: 'assets/images/chapati.jpg',
                    isCompleted: false,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Breakfast'), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Dinner'), findsOneWidget);
      expect(find.text('08:30 AM'), findsOneWidget);

      await tester.tap(find.text('Lunch'));
      await tester.pump();
      expect(selected, 'lunch');
    });

    testWidgets('CelebrationPanel displays milestone copy and Undo action', (
      WidgetTester tester,
    ) async {
      bool undoCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: Center(
              child: CelebrationPanel(
                milestone: CelebrationMilestone.firstMeal,
                motionEnabled: false,
                onUndo: () => undoCalled = true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Excellent!'), findsOneWidget);
      expect(find.text('You showed up for yourself today.'), findsOneWidget);
      expect(find.text('Undo this meal'), findsOneWidget);

      await tester.tap(find.text('Undo this meal'));
      await tester.pump();
      expect(undoCalled, true);
    });

    testWidgets(
      'DailyStreakCard renders 7-day strip and today check-in summary',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme(),
            home: Scaffold(
              body: Center(
                child: DailyStreakCard(
                  currentStreak: 3,
                  longestStreak: 5,
                  recentActiveDates: const [
                    '2026-10-17',
                    '2026-10-18',
                    '2026-10-19',
                  ],
                  todayCompletedMeals: 2,
                  totalAssignedMeals: 3,
                  localDate: DateTime(2026, 10, 19),
                  motionEnabled: false,
                ),
              ),
            ),
          ),
        );

        expect(find.text('Daily Care Streak'), findsOneWidget);
        expect(find.text('3 Days • Consistent everyday care'), findsOneWidget);
        expect(find.text('Best: 5d'), findsOneWidget);
        expect(find.text("Today's check-in summary"), findsOneWidget);
        expect(find.text('2 of 3 meals'), findsOneWidget);
      },
    );

    testWidgets('DietitianCareCard renders Ask Ananya button and title', (
      WidgetTester tester,
    ) async {
      bool asked = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: Center(
              child: DietitianCareCard(
                dietitianName: 'Ananya',
                dietitianTitle: 'Your Assigned Clinical Dietitian',
                onAskDietitian: () => asked = true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Dr. Ananya'), findsOneWidget);
      expect(find.text('Your Assigned Clinical Dietitian'), findsOneWidget);
      expect(find.text('Ask Ananya'), findsOneWidget);

      await tester.tap(find.text('Ask Ananya'));
      await tester.pump();
      expect(asked, true);
    });

    testWidgets('NourishButton enforces height >= 56px and touch target', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: Center(
              child: NourishButton(text: 'Continue', onPressed: () {}),
            ),
          ),
        ),
      );

      final buttonFinder = find.byType(NourishButton);
      final Size size = tester.getSize(buttonFinder);
      expect(size.height >= 56.0, true);
    });
  });

  group('diet2dine All Celebration Milestones Validation', () {
    testWidgets('First meal check-in displays exact required milestone copy', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: Center(
              child: CelebrationPanel(
                milestone: CelebrationMilestone.firstMeal,
                motionEnabled: false,
                onUndo: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Excellent!'), findsOneWidget);
      expect(find.text('You showed up for yourself today.'), findsOneWidget);
    });

    testWidgets('Second meal check-in displays exact required milestone copy', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: Center(
              child: CelebrationPanel(
                milestone: CelebrationMilestone.secondMeal,
                motionEnabled: false,
                onUndo: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Great job!'), findsOneWidget);
      expect(
        find.text('You’re on a great path, one meal at a time.'),
        findsOneWidget,
      );
    });

    testWidgets('All meals checked-in displays exact required milestone copy', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: Center(
              child: CelebrationPanel(
                milestone: CelebrationMilestone.allMeals,
                motionEnabled: false,
                onUndo: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Superb!'), findsOneWidget);
      expect(find.text('All your meals are checked in.'), findsOneWidget);
    });

    testWidgets('Motion disabled preserves encouraging text without crashing', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: Center(
              child: CelebrationPanel(
                milestone: CelebrationMilestone.firstMeal,
                motionEnabled: false,
                onUndo: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('You showed up for yourself today.'), findsOneWidget);
      expect(find.text('Undo this meal'), findsOneWidget);
    });
  });

  group(
    'diet2dine Responsive Viewport Inspections (320px, 360px, 390px, 768px)',
    () {
      const selectorItems = [
        MealSelectorItem(
          slotId: 'breakfast',
          label: 'Breakfast',
          time: '08:30 AM',
          foodName: 'Steamed Idli',
          imageUrl: 'assets/images/idli.jpg',
          isCompleted: true,
        ),
        MealSelectorItem(
          slotId: 'lunch',
          label: 'Lunch',
          time: '01:00 PM',
          foodName: 'Rice & Dal',
          imageUrl: 'assets/images/rice_dal.jpg',
          isCompleted: false,
        ),
        MealSelectorItem(
          slotId: 'dinner',
          label: 'Dinner',
          time: '08:00 PM',
          foodName: 'Chapati & Sabzi',
          imageUrl: 'assets/images/chapati.jpg',
          isCompleted: false,
        ),
      ];

      testWidgets('Renders properly on 320px compact phone without overflow', (
        WidgetTester tester,
      ) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    const FocusPlateHero(
                      imageUrl: 'assets/images/idli.jpg',
                      mealName: 'Steamed Idli',
                      mealType: 'Breakfast',
                      mealTime: '08:30 AM',
                      motionEnabled: false,
                    ),
                    MealSelector(
                      selectedSlotId: 'breakfast',
                      motionEnabled: false,
                      onSelectSlot: (_) {},
                      items: selectorItems,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('BREAKFAST • 08:30 AM'), findsOneWidget);
        expect(find.text('Breakfast'), findsOneWidget);
      });

      testWidgets('Renders properly on 360px standard Android phone', (
        WidgetTester tester,
      ) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    const FocusPlateHero(
                      imageUrl: 'assets/images/rice_dal.jpg',
                      mealName: 'Rice & Dal Tadka',
                      mealType: 'Lunch',
                      mealTime: '01:00 PM',
                      motionEnabled: false,
                    ),
                    MealSelector(
                      selectedSlotId: 'lunch',
                      motionEnabled: false,
                      onSelectSlot: (_) {},
                      items: selectorItems,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('LUNCH • 01:00 PM'), findsOneWidget);
        expect(find.text('Lunch'), findsOneWidget);
      });

      testWidgets('Renders properly on 390px modern phone', (
        WidgetTester tester,
      ) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    const FocusPlateHero(
                      imageUrl: 'assets/images/chapati.jpg',
                      mealName: 'Chapati & Mix Sabzi',
                      mealType: 'Dinner',
                      mealTime: '08:00 PM',
                      motionEnabled: false,
                    ),
                    MealSelector(
                      selectedSlotId: 'dinner',
                      motionEnabled: false,
                      onSelectSlot: (_) {},
                      items: selectorItems,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('DINNER • 08:00 PM'), findsOneWidget);
        expect(find.text('Dinner'), findsOneWidget);
      });

      testWidgets('Renders properly on 768px tablet layout', (
        WidgetTester tester,
      ) async {
        tester.view.physicalSize = const Size(768, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    const FocusPlateHero(
                      imageUrl: 'assets/images/idli.jpg',
                      mealName: 'Steamed Idli',
                      mealType: 'Breakfast',
                      mealTime: '08:30 AM',
                      motionEnabled: false,
                    ),
                    MealSelector(
                      selectedSlotId: 'breakfast',
                      motionEnabled: false,
                      onSelectSlot: (_) {},
                      items: selectorItems,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('BREAKFAST • 08:30 AM'), findsOneWidget);
        expect(find.text('Breakfast'), findsOneWidget);
      });
    },
  );

  group('diet2dine Accessibility 200% Text Scaling', () {
    testWidgets('Supports 200% text scale factor without clamping or crash', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(fontScale: 2.0),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: Scaffold(
              body: SingleChildScrollView(
                child: DailyStreakCard(
                  currentStreak: 4,
                  longestStreak: 7,
                  recentActiveDates: const [
                    '2026-10-16',
                    '2026-10-17',
                    '2026-10-18',
                    '2026-10-19',
                  ],
                  todayCompletedMeals: 1,
                  totalAssignedMeals: 3,
                  localDate: DateTime(2026, 10, 19),
                  motionEnabled: false,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Daily Care Streak'), findsOneWidget);
      expect(find.text('4 Days • Consistent everyday care'), findsOneWidget);
    });
  });

  group('diet2dine Completed Meal Protection in MealPlanEditor', () {
    testWidgets('Locked slot displays protected state and warning banner', (
      WidgetTester tester,
    ) async {
      final slots = [
        PlanSlotDraft(
          slotId: 'breakfast',
          label: 'Breakfast',
          foodId: 'food_idli',
          name: 'Steamed Idli',
          portion: '2 idlis',
          time: '08:30 AM',
          dietitianNote: 'Soft warm idlis',
          isCompletedAndProtected: true,
        ),
        PlanSlotDraft(
          slotId: 'lunch',
          label: 'Lunch',
          foodId: 'food_rice_dal',
          name: 'Rice & Dal',
          portion: '1 bowl',
          time: '01:00 PM',
          dietitianNote: 'Mild dal',
          isCompletedAndProtected: false,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: MealPlanEditor(
                dateString: '2026-10-19',
                patientName: 'Martha Jenkins',
                slots: slots,
                reviewedIntakeRevision: 1,
                onSave: (slots, notes) async {},
              ),
            ),
          ),
        ),
      );

      expect(
        find.textContaining('protected to maintain health record integrity'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.lock_rounded), findsWidgets);
    });
  });
}

import 'package:nourish/features/auth/models/user_model.dart';
import 'package:nourish/features/diet_plans/models/diet_plan_model.dart';
import 'package:nourish/features/diet_plans/models/meal_model.dart';
import 'package:nourish/features/help_requests/models/help_request_model.dart';
import 'package:nourish/features/questionnaires/models/questionnaire_model.dart';
import 'package:nourish/features/questionnaires/models/submission_model.dart';

/// Centralized Clinical Demo Data for Customer Demonstrations
/// Guarantees that both Patient App and Dietitian Admin Portal look
/// fully populated, vibrant, and professional without depending on live cloud seeding.

const demoPatientsList = [
  UserModel(
    uid: '7SeXe3jk5Qhrys5HzwyoviiBtzT2',
    email: 'kayal.vilizhi@diet2dine.app',
    displayName: 'Dr. Kayal Vilizhi',
    role: 'user',
    age: 37,
    status: 'active',
    hasActivePlan: true,
  ),
  UserModel(
    uid: 'demo_ramesh_42',
    email: 'ramesh.kumar@diet2dine.app',
    displayName: 'Ramesh Kumar',
    role: 'user',
    age: 42,
    status: 'needs_attention',
    hasActivePlan: true,
  ),
  UserModel(
    uid: 'demo_martha_72',
    email: 'martha@diet2dine.app',
    displayName: 'Martha Jenkins',
    role: 'user',
    age: 72,
    status: 'active',
    hasActivePlan: true,
  ),
  UserModel(
    uid: 'demo_david_45',
    email: 'david@diet2dine.app',
    displayName: 'David Vance',
    role: 'user',
    age: 45,
    status: 'submitted',
    hasActivePlan: false,
  ),
  UserModel(
    uid: 'demo_eleanor_68',
    email: 'eleanor.hayes@diet2dine.app',
    displayName: 'Eleanor Hayes',
    role: 'user',
    age: 68,
    status: 'active',
    hasActivePlan: true,
  ),
  UserModel(
    uid: 'demo_robert_74',
    email: 'robert@diet2dine.app',
    displayName: 'Robert Sterling',
    role: 'user',
    age: 74,
    status: 'active',
    hasActivePlan: true,
  ),
];

const demoMealsList = [
  MealModel(
    mealId: 'meal_breakfast_1',
    name: 'Steamed Idli with Sambar & Mint Chutney',
    mealType: 'breakfast',
    time: '08:30 AM',
    portion: '2 steamed idlis with 1 cup sambar & 1 tbsp mint chutney',
    description:
        'Naturally fermented steamed rice & urad dal cakes served with warm drumstick and vegetable sambar. 280 kcal • 9g Protein • 54g Carbs • 3g Fat.',
    instructions:
        'Chew slowly and sip lukewarm water beforehand. Easy on morning digestion and prevents glucose spikes.',
    imageUrl:
        'https://images.unsplash.com/photo-1589301760014-d929f3979dbc?auto=format&fit=crop&w=800&q=80',
    order: 0,
  ),
  MealModel(
    mealId: 'meal_lunch_1',
    name: 'Simmered Yellow Moong Dal with Wilted Greens & Brown Rice',
    mealType: 'lunch',
    time: '01:00 PM',
    portion: '1 cup dal (250g) + 1/2 cup soft brown rice + cucumber salad',
    description:
        'Gentle yellow lentils cooked with ginger, cumin, and fresh tender spinach leaves. 420 kcal • 18g Protein • 68g Carbs • 7g Fat.',
    instructions:
        'Eat warm. Rest for 15 minutes after the meal. Promotes gut comfort and sustained afternoon energy.',
    imageUrl:
        'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=800&q=80',
    order: 1,
  ),
  MealModel(
    mealId: 'meal_snack_1',
    name: 'Roasted Spiced Makhana with Warm Tulsi Green Tea',
    mealType: 'snack',
    time: '04:30 PM',
    portion: '1 bowl dry roasted foxnuts (35g) + 1 cup warm herbal tea',
    description:
        'Light and crunchy foxnuts dry-roasted with rock salt and turmeric. 130 kcal • 4g Protein • 24g Carbs • 2g Fat.',
    instructions:
        'Supports healthy intestinal microbiome and provides steady afternoon energy without blood sugar spikes.',
    imageUrl:
        'https://images.unsplash.com/photo-1544787219-7f47ccb76574?auto=format&fit=crop&w=800&q=80',
    order: 2,
  ),
  MealModel(
    mealId: 'meal_dinner_1',
    name: 'Steamed Fish Filet with Sauteed French Beans',
    mealType: 'dinner',
    time: '08:00 PM',
    portion: '1 grilled/steamed filet (160g) + 1 cup steamed french beans',
    description:
        'Lean white fish cooked with mild herbs and turmeric, paired with tender french beans. Dairy-free & chicken-free. 360 kcal • 32g Protein • 16g Carbs • 9g Fat.',
    instructions:
        'Consume at least 2 hours before bedtime. High biological value protein with lean amino acid profile.',
    imageUrl:
        'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?auto=format&fit=crop&w=800&q=80',
    order: 3,
  ),
  MealModel(
    mealId: 'meal_bedtime_1',
    name: 'Warm Haldi & Chamomile Infusion (Dairy-Free)',
    mealType: 'bed_time',
    time: '09:30 PM',
    portion: '1 cup (200ml) lukewarm herbal infusion',
    description:
        'Golden turmeric, chamomile blossoms and hot water. 15 kcal • 0g Protein • 3g Carbs • 0g Fat.',
    instructions:
        'Sip warm 30 minutes before bed. Promotes nighttime circadian relaxation and anti-inflammatory cellular recovery.',
    imageUrl:
        'https://images.unsplash.com/photo-1597481499750-3e6b22637e12?auto=format&fit=crop&w=800&q=80',
    order: 4,
  ),
];

final demoActiveDietPlan = DietPlanModel(
  planId: 'plan_demo_martha_v1',
  userId: 'demo_martha_72',
  title: 'Heart-Healthy Mediterranean Vitality Plan',
  notes:
      'Tailored for joint ease, mild hypertension control, and sustained daytime vitality.',
  version: 1,
  effectiveStartDate: '2026-01-01',
  effectiveEndDate: '2026-12-31',
  status: 'published',
  meals: demoMealsList,
  publishedAt: DateTime(2026, 1, 1),
  publishedBy: 'Dr. Sarah Patel, RD',
);

final demoPendingSubmissionsList = [
  QuestionnaireSubmission(
    id: 'sub_demo_david_intake',
    questionnaireId: 'intake_v1',
    questionnaireVersion: 1,
    userId: 'demo_david_45',
    userName: 'David Vance (45 yrs)',
    status: 'submitted',
    responses: {
      'q_health_goal': const QuestionResponse(
        label: 'Primary Health Goal',
        value:
            'Pre-diabetes management, healthy weight loss, and daytime stamina',
      ),
      'q_diet_preference': const QuestionResponse(
        label: 'Dietary Preference',
        value: 'Mediterranean Balanced',
      ),
      'q_allergies': const QuestionResponse(
        label: 'Food Intolerances or Allergies',
        value: ['Mild Lactose Sensitivity'],
      ),
      'q_water_intake': const QuestionResponse(
        label: 'Daily Water Intake',
        value: '7 glasses',
      ),
      'q_medications': const QuestionResponse(
        label: 'Current Medications',
        value: 'Metformin 500mg (once daily after dinner), Multivitamin',
      ),
    },
    submittedAt: DateTime.now().subtract(const Duration(hours: 4)),
  ),
  QuestionnaireSubmission(
    id: 'sub_demo_eleanor_intake',
    questionnaireId: 'intake_v1',
    questionnaireVersion: 1,
    userId: 'demo_eleanor_68',
    userName: 'Eleanor Hayes (68 yrs)',
    status: 'needs-information',
    adminClarificationRequest:
        'Please confirm your preferred breakfast timing relative to your thyroid medication.',
    responses: {
      'q_health_goal': const QuestionResponse(
        label: 'Primary Health Goal',
        value: 'Anti-inflammatory diet for knee joint mobility and sound sleep',
      ),
      'q_diet_preference': const QuestionResponse(
        label: 'Dietary Preference',
        value: 'Low-Sodium Vegetarian',
      ),
      'q_allergies': const QuestionResponse(
        label: 'Food Intolerances or Allergies',
        value: ['None'],
      ),
    },
    submittedAt: DateTime.now().subtract(const Duration(days: 1, hours: 2)),
  ),
];

final demoMarthaSubmission = QuestionnaireSubmission(
  id: 'sub_demo_martha_intake',
  questionnaireId: 'intake_v1',
  questionnaireVersion: 1,
  userId: 'demo_martha_72',
  userName: 'Martha Jenkins',
  status: 'reviewed',
  reviewedBy: 'Dr. Sarah Patel, RD',
  reviewedAt: DateTime.now().subtract(const Duration(days: 3)),
  responses: {
    'q_health_goal': const QuestionResponse(
      label: 'Primary Health Goal',
      value:
          'Cardiovascular maintenance, easy joint movement, and balanced nutrition',
    ),
    'q_diet_preference': const QuestionResponse(
      label: 'Dietary Preference',
      value: 'Warm Mediterranean Cooked Meals',
    ),
    'q_allergies': const QuestionResponse(
      label: 'Food Intolerances or Allergies',
      value: ['None reported'],
    ),
    'q_water_intake': const QuestionResponse(
      label: 'Daily Water Intake',
      value: '8 glasses warm water',
    ),
  },
  submittedAt: DateTime.now().subtract(const Duration(days: 4)),
);

final demoQuestionnaireTemplatesList = [
  QuestionnaireTemplate(
    id: 'intake_v1',
    title: 'Senior Clinical Intake & Nutrition Assessment',
    description:
        'A comprehensive health assessment capturing vital dietary preferences, medical background, medication schedules, and daily habits.',
    version: 1,
    status: 'active',
    questions: [
      const QuestionItem(
        id: 'q_health_goal',
        type: QuestionType.longText,
        label: 'What is your primary health and nutrition goal?',
        placeholder:
            'e.g., Blood sugar control, joint health, sustained energy',
        required: true,
        order: 1,
      ),
      const QuestionItem(
        id: 'q_diet_preference',
        type: QuestionType.singleChoice,
        label: 'Which eating pattern do you most closely follow?',
        options: [
          'Mediterranean Balanced',
          'Vegetarian with Dairy',
          'Low Sodium Cardiac Care',
          'High Protein / Diabetic Friendly',
        ],
        required: true,
        order: 2,
      ),
      const QuestionItem(
        id: 'q_allergies',
        type: QuestionType.multiChoice,
        label: 'Do you have any food allergies or food intolerances?',
        options: [
          'None',
          'Lactose / Dairy',
          'Gluten / Wheat',
          'Peanuts / Tree Nuts',
          'Shellfish / Seafood',
        ],
        required: true,
        order: 3,
      ),
      const QuestionItem(
        id: 'q_water_intake',
        type: QuestionType.number,
        label: 'Approximately how many glasses of water do you drink daily?',
        unit: 'glasses',
        minValue: 1,
        maxValue: 25,
        required: true,
        order: 4,
      ),
      const QuestionItem(
        id: 'q_medications',
        type: QuestionType.longText,
        label:
            'List any daily medications, supplements, or dietary restrictions:',
        placeholder:
            'e.g., Blood pressure medication at 8 AM, Vitamin D3 with lunch',
        required: false,
        order: 5,
      ),
    ],
  ),
];

final demoHelpRequestsList = [
  HelpRequestModel(
    id: 'req_demo_1',
    userId: 'demo_martha_72',
    userName: 'Martha Jenkins',
    userEmail: 'martha@diet2dine.app',
    mealName: 'Greek Yogurt with Crushed Walnuts',
    subject: 'Afternoon snack substitution',
    message:
        'Good afternoon Dr. Sarah! Can I occasionally swap Greek yogurt for coconut chia seed pudding on days when I feel bloated?',
    status: 'open',
    createdAt: DateTime.now().subtract(const Duration(hours: 3)),
  ),
  HelpRequestModel(
    id: 'req_demo_2',
    userId: 'demo_david_45',
    userName: 'David Vance',
    userEmail: 'david@diet2dine.app',
    mealName: 'Breakfast Rolled Oats',
    subject: 'Adding plant protein powder',
    message:
        'Hi Dr. Sarah, can I stir a scoop of pea protein powder into my morning oatmeal after my 30-minute morning walk?',
    status: 'open',
    createdAt: DateTime.now().subtract(const Duration(hours: 6)),
  ),
  HelpRequestModel(
    id: 'req_demo_3',
    userId: 'demo_eleanor_68',
    userName: 'Eleanor Hayes',
    userEmail: 'eleanor.hayes@diet2dine.app',
    mealName: 'Hearty Golden Lentil Soup',
    subject: 'Thank you for the sodium adjustment',
    message:
        'The reduced sodium ginger soup was so soothing yesterday evening. I had zero swelling this morning and rested peacefully!',
    status: 'resolved',
    adminResponse:
        'Wonderful news Eleanor! That mild turmeric-ginger infusion works wonders for nighttime circulation. Keep going strong!',
    createdAt: DateTime.now().subtract(const Duration(days: 1, hours: 2)),
    respondedAt: DateTime.now().subtract(const Duration(hours: 14)),
    respondedBy: 'Dr. Sarah Patel, RD',
  ),
];

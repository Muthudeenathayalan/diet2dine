# Diet 2 Dine (nourish.) — A little care, every day.

**Diet 2 Dine** is a complete, production-grade Flutter + Firebase application designed to help older adults and parents follow personalized, dietitian-authored meal plans, book clinical nutritionist consultations, and track daily health vitals across a clean side-by-side layout.

---

## Diet 2 Dine Features (from Design Specification)

1. **Logo & Welcome**: Circular navy and gold brand badge with *"Welcome to Diet 2 Dine"*.
2. **Consult a Nutritionist**: Tap *"Upload my details then book now"* to submit health goals, medical notes, select preferred appointment slots, and book clinical dietitian sessions.
3. **Horizontal Side-by-Side Grid**: Features arranged side-by-side in a 3-column grid rather than vertically stacked lists:
   - **Weight**: Log daily weight, monitor target weight and historical trends.
   - **Diet Plan**: View meals, nutrition guidelines, and weekly meal schedule.
   - **Water**: Log hydration in 250ml glasses towards daily 2.0L / 8-glass goals.
   - **Step Tracker**: Track steps, distance in km, and calories with movement tips.
   - **Workouts**: Low-impact, joint-safe mobility and chair-assisted exercises.
   - **Sleep**: Track sleep hours, bedtimes, and rest quality ratings.
   - **BGL**: Fasting, Post-Meal, and Random Blood Glucose Levels (mg/dL) with target clinical benchmarks.
   - **Medications & Supplements**: Daily pill and vitamin checklist with morning/afternoon/night scheduling.
   - **Reports**: Upload and view private diagnostic tests and lab reports.
   - **Recipes**: Dietitian-curated nutritious recipes with ingredients and prep steps.
   - **Bill**: View active care plan invoices, receipts, and payment status.
   - **Terms & Conditions**: Clinical disclaimers, data privacy, and service terms.

---

## 1. Architecture & Technology Stack

- **Client App**: Flutter (Dart 3.8+ / Flutter 3.38+) supporting Web and Mobile (Android / iOS).
- **State Management & DI**: Riverpod 3 (`Notifier`, `NotifierProvider`, `StreamProvider`).
- **Routing & Navigation**: GoRouter with reactive authentication & role guard redirects.
- **Backend & Cloud Services**:
  - **Firebase Authentication**: Email/Password with custom claims (`{ admin: true }`).
  - **Cloud Firestore**: Realtime collections, compound queries, and subcollections.
  - **Cloud Storage**: Secure private medical/health report storage.
  - **Cloud Functions (TypeScript)**: Authoritative transactions for meal check-in, streak calculation, diet plan publishing, and administrative bootstrapping.
- **Local Development**: Firebase Emulator Suite (`auth: 9099`, `firestore: 8080`, `functions: 5001`, `storage: 9199`).

---

## 2. Visual Design & Accessibility System

### Color Palette Tokens
| Token | Hex | Usage |
|---|---|---|
| **Background** | `#FFF8F1` | Warm cream screen background (*Strictly no green backgrounds*) |
| **Card Surface** | `#FFFDFA` | Elevated surfaces and card containers |
| **Peach Surface** | `#FAE8DC` | Section banners, subtle highlights |
| **Streak Card** | `#F8E0CE` | Daily streak card background |
| **Primary Accent** | `#A63E27` | Terracotta primary buttons, key actions, progress bars |
| **Main Text** | `#3C2E27` | Warm dark brown for high-contrast typography |
| **Secondary Text**| `#6E5B50` | Subtitles, captions, metadata |
| **Border** | `#E8D9CD` | Hairline dividers and card borders |

### Older Adult Accessibility Features
- **Readable Typography**: Base body text at 18 logical pixels with DM Sans, headings in DM Serif Display.
- **Touch Targets**: Minimum $48 \times 48$ logical pixels for all interactive controls.
- **Larger Text Toggle**: Persistent 1.25x scaling multiplier for relaxed reading.
- **Gentle Motion Toggle**: Disables dynamic confetti and animations; displays clear, static confirmations instead.
- **Adaptive Layouts**: Fluid responsive layouts scaling from 320px mobile screens to wide desktop workspaces.

---

## 3. Daily Streak Rules & Formula

A streak measures consecutive local calendar days with at least one completed meal check-in.
1. **Rule 1**: New accounts start at zero streak days.
2. **Rule 2**: The first qualifying check-in starts a 1-day streak.
3. **Rule 3**: Multiple meals checked in on the same local date do not duplicate streak days.
4. **Rule 4**: A check-in on the consecutive next calendar day increments the streak.
5. **Rule 5**: If today has no check-in yet but yesterday qualified, yesterday's streak is preserved while today remains open.
6. **Rule 6**: A missed full calendar day resets the streak counter to zero.
7. **Rule 7**: Following a missed day, the next recorded meal check-in starts a new 1-day streak.
8. **Rule 8**: Undoing the only recorded meal of the day reverts today's qualification and rolls back the streak.
9. **Timezone Authority**: Check-ins are anchored to the user's configured IANA timezone (default `Asia/Kolkata`) with trusted server timestamps.

---

## 4. End-to-End Workflow

```mermaid
sequenceDiagram
    autonumber
    actor Admin as Dietitian (Admin)
    actor User as Patient (User)
    participant Cloud as Firebase & Cloud Functions

    Admin->>Cloud: 1. Publishes & Assigns Intake Questionnaire
    User->>Cloud: 2. Submits Intake Answers & Private Reports
    Admin->>Cloud: 3. Reviews Submissions & Authors Personalized Diet Plan
    Admin->>Cloud: 4. Publishes Immutable Diet Plan Version
    User->>Cloud: 5. Views Today's Assigned Meals & Checks In
    Cloud->>Cloud: 6. Validates & Updates Consecutive Streak (Transaction)
    User->>User: 7. Gentle Confetti & Encouraging Feedback
    Admin->>Cloud: 8. Monitors Patient Progress & Responds to Help Requests
```

---

## 5. Local Setup & Running Instructions

### Prerequisites
- Flutter SDK (3.24+ / 3.38+ compatible)
- Node.js (v18+) & npm
- Firebase CLI (`npm install -g firebase-tools`)

### Step 1: Install Dependencies
```bash
# Flutter dependencies
flutter pub get

# Cloud Functions dependencies
cd functions
npm install
npm run build
cd ..
```

### Step 2: Start Firebase Local Emulators
Run the Firebase Emulator Suite in a terminal window:
```bash
firebase emulators:start
```
The emulator UI will be available at `http://127.0.0.1:4000/`.

### Step 3: Seed Demo Accounts & Data
In another terminal, populate the local emulator with initial demo accounts:
```bash
node scripts/seed_emulator.js
```
This generates:
- **Dietitian Admin**: `dr.sarah@nourish.com` (Password: `Nourish@123`)
- **Active Patient (Martha)**: `martha@nourish.com` (Password: `Nourish@123`) — Has an active diet plan and an active 2-day streak.
- **Pending Intake Patient (David)**: `david@nourish.com` (Password: `Nourish@123`) — Has a submitted questionnaire awaiting dietitian review.
- **Standard Intake Questionnaire**: `intake_v1` with 8 structured questions.

### Step 4: Run the Application

#### For Web (Recommended for Admin & Responsive Testing):
```bash
flutter run -d chrome
```

#### For Android Emulator:
```bash
flutter run -d android
```

---

## 6. Admin Bootstrapping

To assign administrative privileges to any user account:

### Method A: Admin Bootstrap Script (Local Emulator / Service Account)
```bash
node scripts/bootstrap_admin.js <USER_EMAIL>
```
*Example:*
```bash
node scripts/bootstrap_admin.js admin@nourish.com
```

### Method B: Cloud Function Call (Local Dev / Emulator)
Call the `bootstrapAdmin` Cloud Function with the target UID:
```json
{
  "targetUid": "USER_FIREBASE_UID",
  "secretKey": "nourish-dev-bootstrap-key"
}
```

---

## 7. Security Rules Summary

- **Firestore (`firestore.rules`)**:
  - `users/{uid}`: Readable by owner and authenticated admins; ordinary users cannot alter `role`, `assignedAdminId`, or status.
  - `diet_plans/{id}`: Plans readable by assigned user and admin; writeable only by admins or through the authoritative `publishDietPlan` Cloud Function.
  - `meal_logs/{id}`: Submissions validated; writeable by owner and admin.
  - `streak_stats/{uid}`: Read-only for patient; authoritative updates restricted to Cloud Functions transactions.
- **Storage (`storage.rules`)**:
  - `reports/{userId}/*`: Strictly accessible only to the patient owning the folder and dietitians with verified `admin == true` custom claims.

---

## 8. Production Deployment Guide

1. **Connect Real Firebase Project**:
   ```bash
   flutterfire configure
   ```
2. **Deploy Cloud Functions**:
   ```bash
   cd functions && npm run build && firebase deploy --only functions
   ```
3. **Deploy Security Rules & Indexes**:
   ```bash
   firebase deploy --only firestore:rules,storage:rules,firestore:indexes
   ```
4. **Deploy Web Hosting (Optional)**:
   ```bash
   flutter build web --release
   firebase deploy --only hosting
   ```
5. **Firebase Billing Prerequisite**: Cloud Functions (2nd Gen / Node 18+) requires the Firebase Blaze (Pay-as-you-go) plan.

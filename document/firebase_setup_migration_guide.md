# AgroGrade — Firebase Setup & Migration Guide

This walkthrough guides you step-by-step through configuring your Firebase project, deploying rules/indexes, and refactoring the AgroGrade screens from raw service calls to Riverpod-driven providers.

---

## 🛠️ Step 1: Install & Set Up Firebase CLI

Before deploying rules or configuring the app, you must install the Firebase CLI and log into your Apple/Google Developer system.

### 1. Install Node.js & Firebase Tools
If you do not have Firebase CLI installed on your Mac, run:
```bash
# Using Homebrew (Recommended)
brew install firebase-cli

# Or using NPM
npm install -g firebase-tools
```

### 2. Login to your Apple/Google Firebase account
Authenticate your command line with Firebase:
```bash
firebase login
```
*This will open your default browser. Select the Google account associated with your Firebase project.*

---

## 🚀 Step 2: Install and Run FlutterFire CLI

The **FlutterFire CLI** registers your Flutter apps (iOS, Android, Web) in your Firebase Console and generates `firebase_options.dart`.

### 1. Install FlutterFire CLI Globally
Run the following Dart command:
```bash
dart pub global activate flutterfire_cli
```

### 2. Configure environment PATH (Important Mac Gotcha)
If you get a warning that `flutterfire` is not in your path, add it to your terminal session:
```bash
export PATH="$PATH":"$HOME/.pub-cache/bin"
```
> [!NOTE]
> To save this permanently, add the line above to your `~/.zshrc` file:
> `echo 'export PATH="$PATH":"$HOME/.pub-cache/bin"' >> ~/.zshrc`

### 3. Run FlutterFire Configure
Navigate to your Flutter app directory and run configure:
```bash
cd agrograde_flutter
flutterfire configure
```
* **Step-by-step interactive CLI**:
  1. Select your Firebase Project (e.g., `agrograde-xxxx` or create a new one).
  2. Select all target platforms: `android`, `ios`, `web`.
  3. Press Enter. The CLI will automatically create the configuration files on Firebase Console and generate `lib/firebase_options.dart` inside your project.

---

## 🔒 Step 3: Deploy Security Rules & Indexes

Now you can upload the security rules and performance indexes we created directly to your Firestore database.

### 1. Initialize Firebase Project locally
From the `agrograde_flutter` directory:
```bash
firebase use --add
```
*Select your Firebase project from the list and give it an alias (e.g. `default`).*

### 2. Deploy rules and indexes
Run this single command:
```bash
firebase deploy --only firestore
```
* This deploys:
  * **Firestore Rules** (`firestore.rules`): Ensures staff can only write their own inspections and only admins can modify/delete.
  * **Composite Indexes** (`firestore.indexes.json`): Optimizes history sorting (`timestamp DESC` queries).

---

## ⚙️ Step 4: Enable Firebase in code (`main.dart`)

Currently, the app skips Firebase initialization if configuration is missing. Now that you have `firebase_options.dart`, enable it.

1. Open `lib/main.dart`.
2. Update the import section:
   ```dart
   // REPLACE:
   // // TODO: After running `flutterfire configure`, uncomment this line:
   // // import 'firebase_options.dart';
   
   // WITH:
   import 'firebase_options.dart';
   ```
3. Update the `main()` initialization function:
   ```dart
   // REPLACE:
   // try {
   //   await Firebase.initializeApp();
   // } catch (_) {
   //   // Firebase not yet configured — app will run with mock/local data.
   // }
   
   // WITH:
   await Firebase.initializeApp(
     options: DefaultFirebaseOptions.currentPlatform,
   );
   ```

---

## 🔄 Step 5: Migrate Screens to Providers (Gradual Rollout)

Migrate the screens to utilize the new Riverpod providers (`staffInspectionsProvider`, `todayCountsProvider`, etc.) instead of direct `FirestoreService` calls.

Here is the exact code change for the first screen:

### 1. Migrating `lib/features/staff/history/history_screen.dart`

**Before (Raw StreamBuilder with FirestoreService):**
```dart
StreamBuilder<List<InspectionModel>>(
  stream: FirestoreService.staffInspectionStream(user.uid),
  builder: (context, snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    // ...
  }
)
```

**After (Riverpod AsyncValue):**
1. Change class to `ConsumerStatefulWidget` and `ConsumerState`.
2. Inside `build` method, read the provider:
```dart
@override
Widget build(BuildContext context) {
  final inspectionsAsync = ref.watch(staffInspectionsProvider);

  return inspectionsAsync.when(
    loading: () => const Center(child: CircularProgressIndicator()),
    error: (err, stack) => Center(child: Text('Error: $err')),
    data: (inspections) {
      if (inspections.isEmpty) {
        return const EmptyHistoryView();
      }
      return ListView.builder(
        itemCount: inspections.length,
        itemBuilder: (context, index) {
          final item = inspections[index];
          return HistoryCard(item: item);
        },
      );
    },
  );
}
```

### 2. Migrating `lib/features/staff/home/staff_home_screen.dart`

To fetch the dashboard KPIs (today's counts):

**Before:**
```dart
FutureBuilder<Map<String, int>>(
  future: FirestoreService.todayStaffCounts(staffId),
  builder: (context, snapshot) { ... }
)
```

**After (Clean Provider):**
```dart
final countsAsync = ref.watch(todayCountsProvider);

countsAsync.when(
  loading: () => const ShimmerKpiLoader(),
  error: (err, stack) => const KpiErrorCard(),
  data: (counts) {
    final total = counts['total'] ?? 0;
    final good = counts['good'] ?? 0;
    final defective = counts['defective'] ?? 0;
    return KpiDashboard(total: total, good: good, defective: defective);
  },
);
```

---

## 💡 Troubleshooting common issues
* **Issue: "Command not found: firebase"**
  * Solution: Double-check your node path or restart your terminal after running `npm install -g firebase-tools`.
* **Issue: iOS Build fails after configuring**
  * Solution: Run `cd ios && pod install --repo-update` to update cocoa pods.
* **Issue: Web/PWA does not load images**
  * Solution: The new architecture saves web images as Base64 inside the Firestore document automatically, eliminating CORS and storage permission issues on Web. Ensure your Firestore rules allow the request.

# AgroGrade Setup & Deployment Guide

This guide provides step-by-step instructions on setting up, building, and deploying the **AgroGrade** cross-platform Flutter application for **Web**, **Android (Mobile & Tablet)**, and **iOS (iPhone & iPad)**.

---

## 📋 Prerequisites

Before starting, ensure your development machine meets the following requirements:

| Platform | Requirements |
| :--- | :--- |
| **All Platforms** | [Flutter SDK](https://docs.flutter.dev/get-started/install) (Stable channel), Dart SDK, and Git. |
| **Android** | Android Studio, Android SDK, and Java Development Kit (JDK 17). |
| **iOS / iPadOS** | macOS, Xcode (latest version), CocoaPods, and an active Apple Developer account (for App Store distribution). |
| **Web** | Any modern browser (Chrome, Safari, Edge, Firefox). |

---

## 🛠️ Step-by-Step Build & Deployment Instructions

### 1. Web Deployment

Flutter Web builds compile Dart code into HTML, CSS, and optimized JavaScript.

#### Build Command:
Run the following command from the `agrograde_flutter` directory:
```bash
flutter build web --release
```

#### Key Output Files:
* Code is generated inside: `build/web/`
* Includes `index.html`, assets, icons, and compiled JavaScript (`main.dart.js`).

#### Hosting Options:
* **Firebase Hosting** (Recommended):
  1. Install Firebase CLI: `npm install -g firebase-tools`
  2. Log in: `firebase login`
  3. Initialize Hosting: `firebase init hosting` (set public directory to `build/web`)
  4. Deploy: `firebase deploy`
* **Vercel / Netlify / GitHub Pages**:
  * Push the code to a Git repository.
  * Connect the repository to your host and configure the build directory to point to `build/web`.
  
> [!NOTE]
> AgroGrade uses Hash-based Routing (`/#/admin/overview`), meaning you don't need complex server URL rewriting rules to prevent `404 Not Found` errors when users refresh deep links.

---

### 2. Android Deployment (Mobile & Tablet)

To release on Android, you must generate a signed release APK or Android App Bundle (AAB).

#### Step A: Configure Firebase
1. Create a project on the [Firebase Console](https://console.firebase.google.com/).
2. Add an Android app with bundle ID (e.g. `com.agrograde.app`).
3. Download the `google-services.json` file and place it in:
   `/android/app/google-services.json`

#### Step B: Set Up Signing Keys
Create a file named `/android/key.properties` containing your keystore credentials:
```properties
storePassword=your_keystore_password
keyPassword=your_key_password
keyAlias=your_key_alias
storeFile=/path/to/your/upload-keystore.jks
```

#### Step C: Build Commands
* **To generate an APK for direct testing / installation:**
  ```bash
  flutter build apk --release
  ```
  *(Output file: `build/app/outputs/flutter-apk/app-release.apk`)*

* **To generate an Android App Bundle (AAB) for Google Play Store:**
  ```bash
  flutter build appbundle --release
  ```
  *(Output file: `build/app/outputs/bundle/release/app-release.aab`)*

---

### 3. iOS & iPadOS Deployment (iPhone & iPad)

Building for iOS requires a macOS environment and Xcode.

#### Step A: Configure Firebase
1. On the Firebase Console, add an iOS app with your bundle ID.
2. Download the `GoogleService-Info.plist` file.
3. Open Xcode, right-click the `Runner` folder, choose **Add Files**, and select `GoogleService-Info.plist`. (Make sure "Copy items if needed" is selected).

#### Step B: Set Up CocoaPods Dependencies
Navigate to the `agrograde_flutter/ios` folder and install dependencies:
```bash
cd ios
pod install
cd ..
```

#### Step C: App Architecture & Signing Settings
1. Open the project in Xcode by double-clicking `/ios/Runner.xcworkspace`.
2. Under the **Runner** project settings -> **Signing & Capabilities** tab:
   * Select your Apple Developer Team.
   * Verify the **Bundle Identifier** matches your Firebase project setup.
3. Verify permissions in `/ios/Runner/Info.plist` (such as Camera permissions for product scanning).

#### Step D: Build & Archive Commands
* **To build for local device testing / simulator testing:**
  ```bash
  flutter build ios --no-codesign
  ```
* **To build an IPAs / archive package for TestFlight / App Store distribution:**
  ```bash
  flutter build ipa --release
  ```
  This command creates a `.ipa` file inside `build/ios/ipa/` ready to upload to App Store Connect using Transporter or Xcode Organizer.

---

## 📱 Tablet Optimization Configuration

AgroGrade uses responsive designs (`LayoutBuilder` and `MediaQuery` check points) to dynamically transition views.

* **Compact Screens (Phone / Portrait, `< 600px`):** Swaps tables to clean card lists, collapses the navigation sidebar into a modal drawer, and centers metrics.
* **Medium/Wide Screens (Tablet / Laptop / Web, `>= 600px` to `>= 900px`):** Shows persistent navigation layouts, horizontal multi-column lists, and grid rows.

To restrict or configure orientations on tablet:
* **Android:** Edit `/android/app/src/main/AndroidManifest.xml` under `<activity>`.
* **iOS / iPadOS:** Check targeted devices (iPhone & iPad) and selected Orientations under deployment info inside Xcode settings.

---

## 🔍 Troubleshooting & Verification

1. **Flutter Diagnostics:** Run `flutter doctor` to ensure all platforms are set up correctly.
2. **Missing Assets:** Ensure the main logo is configured in `/pubspec.yaml` under `assets:`:
   ```yaml
   flutter:
     assets:
       - assets/images/icon-agrograde.jpeg
   ```
3. **Grading Model Missing warning:** If you see `Unable to load asset: "assets/models/fruit_quality.tflite"`, place your trained TensorFlow Lite model file inside `assets/models/` and ensure it is listed in the `pubspec.yaml` assets block.

---

## 🚀 Quick Demo Setup (No Database/Model Integration Required)

If you want to show a live demo of the updated application to your supervisor on a real **iPhone 15 Pro Max** without dealing with databases (Firebase) or trained model file setup, you have two simple options:

---

### Option A: Deploy to GitHub Pages (Web Demo - Easiest & Fastest)
Since you are already hosting this on GitHub, you can host the Web version of your app on GitHub Pages for free. Your supervisor can open the link directly on their phone, and because of our responsive design upgrades, **it will look and behave exactly like a native app**.

1. **Enable GitHub Actions Pages deployment:**
   Create a file at `.github/workflows/deploy.yml` with the following workflow:
   ```yaml
   name: Deploy Web to GitHub Pages
   on:
     push:
       branches: [ main ]
   jobs:
     build:
       runs-on: ubuntu-latest
       steps:
         - uses: actions/checkout@v3
         - uses: subosito/flutter-action@v2
           with:
             channel: 'stable'
         - run: flutter pub get
         - run: flutter build web --release --base-href "/AgroGrade/"
         - name: Upload artifact
           uses: actions/upload-pages-artifact@v1
           with:
             path: build/web
     deploy:
       needs: build
       runs-on: ubuntu-latest
       permissions:
         pages: write
         id-token: write
       environment:
         name: github-pages
         url: ${{ steps.deployment.outputs.page_url }}
       steps:
         - id: deployment
           uses: actions/deploy-pages@v1
   ```
2. In your GitHub repository settings, go to **Pages** -> **Build and deployment** -> **Source** and set it to **GitHub Actions**.
3. Push your changes. GitHub will build and host the app at:
   `https://<your-username>.github.io/AgroGrade/`
4. Open this URL on your iPhone 15 Pro Max Safari browser. Tap **Share** -> **Add to Home Screen** to run it in clean, fullscreen app mode!

---

### Option B: Run Directly on your iPhone 15 Pro Max (Native App via USB)
You can run the native iOS build directly on your iPhone using Xcode and a free developer signature.

1. **Connect your Phone:** Connect your iPhone 15 Pro Max to your Mac using a USB-C cable.
2. **Enable Developer Mode on iPhone:** 
   * Go to iPhone **Settings** -> **Privacy & Security** -> **Developer Mode** (scroll to the bottom).
   * Turn it on and restart your iPhone as prompted.
3. **Open Xcode:** Open `/ios/Runner.xcworkspace` in Xcode.
4. **Set Up Account & Code Signing (Free):**
   * Select **Runner** in the left sidebar.
   * Go to the **Signing & Capabilities** tab.
   * Under **Team**, select your personal Apple ID/Developer Account. If none is listed, click *Add Account* and log in with your Apple ID.
   * Under **Bundle Identifier**, change the package name slightly (e.g. from `com.example.agrograde` to `com.yourname.agrograde`) so it is unique.
5. **Run the App:**
   * Select your physical **iPhone 15 Pro Max** from the top device target selector.
   * Click the **Play button** (Run) in the top-left of Xcode.
6. **Trust developer profile on iPhone:** 
   * When the installation completes, the app icon will appear on your phone, but it will say "Untrusted Developer".
   * Go to iPhone **Settings** -> **General** -> **VPN & Device Management**.
   * Under Developer App, select your Apple ID email and click **Trust**.
7. You can now launch and run the app directly on your physical device, completely offline, with fully working mock databases and local simulation features!

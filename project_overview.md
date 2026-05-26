# AgroGrade - Project Overview

AgroGrade is an intelligent, cross-platform Flutter application designed to automate and streamline the fruit grading and inspection process using AI vision. It provides an intuitive interface for agricultural staff and supervisors to capture, analyze, and manage fruit quality data directly from the field or warehouse.

## 🚀 Key Features

*   **Cross-Platform Support**: Built with Flutter, supporting native mobile (iOS/Android) and Web/PWA (Progressive Web App).
*   **AI Vision Scanner**: 
    *   Integrated camera interface with real-time viewfinder.
    *   Dynamic zoom controls (1x, 2x, 4x presets and slider) for precise inspection.
    *   Programmatic digital crop to ensure the AI analyzes the exactly targeted area.
    *   Smart camera lens selection (prioritizes rear camera on mobile and PWA).
*   **Fruit Classification**: 
    *   Analyzes images to detect fruit type, grade (e.g., Grade A+), condition status, and confidence level.
    *   Detailed result popup sheet with a rounded, clickable preview of the captured image.
*   **Inspection History**: 
    *   Logs all captured and classified items in a clean, scrollable list.
    *   Interactive, fullscreen, pinch-to-zoom image viewer for post-inspection review.
*   **Platform-Safe Image Handling**: 
    *   Seamlessly manages local file paths on native mobile.
    *   Utilizes Base64 encoding on Web/PWA to bypass browser sandbox restrictions.
*   **Authentication & Role Management**: 
    *   Login interface with supervisor/staff distinction.
    *   Dev Bypass panel for rapid testing and demonstrations.

## 🛠 Technology Stack

*   **Frontend**: Flutter (Dart)
*   **State Management**: Riverpod (`flutter_riverpod`)
*   **Routing**: GoRouter (`go_router`)
*   **Image Processing**: `image` package (for programmatic crop) and `camera` plugin.
*   **Backend & Database**: Firebase Firestore (for storing inspection history) and Firebase Storage.
*   **Deployment**: GitHub Pages (for Web PWA), Xcode/Gradle for native builds.

## 📁 Core Project Structure

The project follows a feature-first architecture to maintain scalability:

```text
agrograde_flutter/
├── lib/
│   ├── core/                  # Core services, themes, and routing
│   │   ├── router/            # GoRouter configuration
│   │   ├── services/          # AiService, FirestoreService, StorageService
│   │   └── theme/             # AppColors, AppTextStyles
│   ├── features/              # Feature modules
│   │   ├── auth/              # Login Screen, AuthProvider
│   │   ├── staff/             # Staff-specific features
│   │   │   ├── camera/        # CameraScreen, ResultSheet, Zoom Controls
│   │   │   ├── history/       # HistoryScreen, Fullscreen Image Viewer
│   │   │   └── home/          # Staff Dashboard
│   └── shared/                # Shared widgets and models
│       └── models/            # InspectionModel, FruitClassification
├── android/                   # Native Android configuration (Launcher icons)
├── ios/                       # Native iOS configuration (AppIcon.appiconset)
└── web/                       # Web entry points and PWA manifest/icons
```

## 🎨 UI/UX Design

AgroGrade prioritizes a premium, dynamic, and highly aesthetic user experience:
*   **Modern Aesthetics**: Incorporates glassmorphism, sleek dark modes, and harmonious color palettes (Mint, Forest Green, Slate).
*   **Micro-interactions**: Smooth transitions, animated scanning brackets, and responsive interactive elements.
*   **Platform Fidelity**: Feels native on iOS and Android while offering a responsive, app-like experience on desktop and mobile web browsers.

## 📦 Deployment & CI/CD

*   **Web**: The application is configured to build and deploy automatically to GitHub Pages via GitHub Actions upon pushes to the `main` branch.
*   **Icons**: A custom Python script (`generate_icons.py`) manages the generation of responsive launcher and PWA icons across all platforms from a single source JPEG.
*   **Versioning**: Semantic versioning is displayed directly on the login screen to track deployment status (e.g., `v1.0.9 · Build 2026.05.26.5`).

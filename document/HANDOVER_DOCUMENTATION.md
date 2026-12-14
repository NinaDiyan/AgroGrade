# AgroGrade — Professional System Handover Documentation

This document serves as the comprehensive system handover documentation for the **AgroGrade** project. It outlines the overall architecture, details every module we have developed, lists the exact files created or modified, and explains the core design decisions and engineering rationales. 

---

## 📂 Project Structure & Architecture Overview

AgroGrade is built using **Flutter (Dart)** and follows a **Clean, Feature-First Architecture** combined with the **Repository Pattern** and **Riverpod State Management**. This enforces a strict separation of concerns, decoupling UI widgets from raw database services, ensuring that the system is easily testable, maintainable, and adaptable for future requirements.

### Architecture Layers

1. **Presentation Layer (`lib/features/` & `lib/shared/widgets/`)**:
   Contains the screen UI widgets, dialog forms, layouts, and page routing. It uses Riverpod providers to reactively consume data streams and trigger actions, ensuring the UI remains stateless and responsive.
2. **State Management & Provider Layer (`lib/core/providers/` & `lib/features/.../auth_provider.dart`)**:
   Uses **Riverpod** (`flutter_riverpod`) to manage and cache app state. It provides reactive wrappers around repositories, handling async loading and error states smoothly in the UI without direct state mutation within the views.
3. **Repository Layer (`lib/core/repositories/`)**:
   Acts as the mediator between the UI/Providers and the low-level data services. It contains the business logic, transaction handling (e.g., Firestore batch operations), error propagation, and seamlessly switches between the live Firebase backend and local mock fallbacks if Firebase is offline or unavailable.
4. **Service Layer (`lib/core/services/`)**:
   Provides clean, low-level wrapper methods for interacting with third-party SDKs (such as Firebase Auth, Firestore, Firebase Storage, and the Local AI TFLite model).
5. **Model Layer (`lib/shared/models/`)**:
   Contains strongly-typed data structures with JSON/Firestore serialization mappings, ensuring complete type safety across the database and application.

---

## 🛠️ Detailed File & Module Walkthrough

Here is a detailed breakdown of the modules we have implemented, including explanations for each file we created or modified.

---

### Module 1: Camera & AI Vision Scanner

The core workflow for field staff is fruit inspection, which requires a robust, responsive, and cross-platform camera capture interface. We have heavily refactored the camera features to be optimized for both native mobile/tablet and web browsers, ensuring reliable AI predictions.

#### Created/Modified Files:
*   [camera_screen.dart](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/lib/features/staff/camera/camera_screen.dart) *(Modified)*:
    *   **Features Added**: 
        1.  **Hardware Zoom Presets & Slider**: Implemented `1x`, `2x`, and `4x` quick-tap zoom buttons along with a smooth slider.
        2.  **Zoom Exception Handling**: Capped the maximum zoom to `4.0x` and added catch statements to prevent crashes on web browsers or devices with hardware limitations (e.g., front-facing cameras or devices that don't support digital zoom).
        3.  **Web Viewfinder Fixes**: Removed the aspect ratio container wrapping on web browsers. Enforced web-native `object-fit: cover` styling to eliminate camera stream distortion or stretching.
        4.  **Web Image Compression**: Added a programmatic image compression step using the `image` library to compress web camera snapshots. This reduces their payload size to stay well under the Firestore 1MB document size limit (due to Base64 storage).
        5.  **Double-Save Prevention**: Added a loading spinner and state flags that disable the save button while the inspection is being uploaded, preventing duplicate database entries.
*   [index.html](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/web/index.html) *(Modified)*:
    *   **Features Added**: Added global CSS inject rules targeting `video` tags inside the camera viewfinder to enforce `object-fit: cover !important` on web targets.
*   [ai_service.dart](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/lib/core/services/ai_service.dart) *(Modified)*:
    *   **Features Added**: Integrated an `isInitialized` check to ensure the TensorFlow Lite classifier models are loaded before processing image buffers.

#### Rationale & Engineering Decisions:
*   **Web-Safe Base64 Storage**: Standard Firebase Storage rules can be complex or fail under CORS on web PWAs. To guarantee 100% web compatibility, the application stores web camera snapshots as Base64-encoded strings directly inside the Firestore document's `imageUrl` field, while native mobile applications upload standard binary JPEG files to Firebase Storage.
*   **Widescreen aspect-ratio bypass**: The default `CameraPreview` widget forces a specific native aspect ratio that breaks layout flow on wide screens or desktops. Bypassing it on Web and using pure HTML/CSS elements ensures a seamless full-screen experience.

---

### Module 2: The Admin Management Dashboard

The Admin Dashboard provides full visibility into the company's agricultural operations. We fully redesigned the management interfaces to follow a premium aesthetic, implement rigorous validation, and remain fully responsive.

#### Created/Modified Files:
*   [supplier_management_screen.dart](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/lib/features/admin/suppliers/supplier_management_screen.dart) *(Modified)*:
    *   **Features Added**: Refactored the suppliers panel to calculate real-time KPI metrics (Good Rate %, Total Inspections) based on inspections. Designed a modern edit/add dialog form with location dropdowns, email validations, and toggle switches to enable/disable suppliers. On mobile, the tables dynamically collapse into clean card layouts.
*   [inventory_matrix_screen.dart](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/lib/features/admin/inventory/inventory_matrix_screen.dart) *(Modified)*:
    *   **Features Added**: Fully redesigned the inventory registry with index numbers, warehouse locations, and supplier associations.
    *   **Inline Registration**: Added an inline "Add Supplier" link next to the supplier dropdown. This opens a nested registration dialog, allowing admins to instantly create a new supplier without losing their current place in the inventory form.
*   [user_management_screen.dart](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/lib/features/admin/users/user_management_screen.dart) *(Modified)*:
    *   **Features Added**: Standardized form inputs to include role selection (Admin, Staff) and account activation. Added clear warn banners warning about Firebase Auth constraints (such as the 100-user limit on standard free-tier projects).
*   [supplier_repository.dart](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/lib/core/repositories/supplier_repository.dart) *(Modified)*:
    *   **Features Added**: Modified the repository `add` method to return the newly created supplier's document ID string, allowing the UI client to construct the `SupplierModel` on-the-fly and instantly pre-select the newly added supplier in dropdown fields.

#### Rationale & Engineering Decisions:
*   **Responsive Fallback**: Hardcoded tables break on narrow screens. We implemented a dynamic `LayoutBuilder` pattern that displays a multi-column data table on screens larger than `600px`, and collapses to stacked, swipeable card lists on screens smaller than `600px` (e.g., mobile phones).
*   **Dropdown Supplier Truncation**: Extended names in supplier dropdowns frequently trigger layout overflows and text-clipping errors. We wrapped dropdown text in truncation rules (`TextOverflow.ellipsis`) and shortened button labels ("Cancel" / "Create") to prevent text wrapping on mobile screens.

---

### Module 3: Reporting & Data Export

To facilitate data analysis, administrators need the ability to export inspection logs. We built an advanced, platform-agnostic reporting module that generates PDFs, Excel files, and CSVs.

#### Created/Modified Files:
*   [export_report_dialog.dart](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/lib/features/admin/overview/widgets/export_report_dialog.dart) *(New)*:
    *   **Features Added**: A full-featured export control panel. Generates custom reports over specified date ranges. Computes aggregate statistics (pass rate, total counts, grades) and compiles data tables.
    *   **Multi-Format Export**: Generates **CSV** (via custom RFC-compliant string buffers), **XLSX** (using the `syncfusion_flutter_xlsio` package, complete with stylized grid headers), and **PDF** (using the `pdf` page layout engine, which renders branding, summary grids, and tabular rows).
*   [export_history_dialog.dart](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/lib/features/admin/overview/widgets/export_history_dialog.dart) *(New)*:
    *   **Features Added**: A secure audit log displaying all previously generated exports. Admins can preview PDF exports directly in their web browser (utilizing iframe overlays), download files on mobile/desktop, or delete logs permanently from the database.
*   [file_saver.dart](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/lib/core/services/file_saver/file_saver.dart) *(New)*:
    *   **Features Added**: Declares the abstract interface signature for the platform-agnostic file saving utility.
*   [file_saver_web.dart](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/lib/core/services/file_saver/file_saver_web.dart) *(New)*:
    *   **Features Added**: Web implementation using HTML Anchor elements and blob-object URLs to trigger native web downloads.
*   [file_saver_native.dart](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/lib/core/services/file_saver/file_saver_native.dart) *(New)*:
    *   **Features Added**: Native iOS/Android implementation using the `path_provider` and `open_file` packages to save files locally to the device storage and instantly open them.
*   [file_saver_stub.dart](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/lib/core/services/file_saver/file_saver_stub.dart) *(New)*:
    *   **Features Added**: A structural interface placeholder to satisfy the Dart compiler during cross-platform imports.
*   [inspection_providers.dart](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/lib/core/providers/inspection_providers.dart) *(Modified)*:
    *   **Features Added**: Introduced Riverpod state providers for tracking export history collections and managing PDF preview streams.
*   [firestore.rules](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/firestore.rules) *(Modified)*:
    *   **Features Added**: Defined read/write rules restricting the `/exports/{id}` Firestore collection to authenticated users with the `admin` role.

#### Rationale & Engineering Decisions:
*   **Platform-Agnostic File Saving**: Saving files in a web browser requires injecting HTML elements into the document body (`universal_html`), whereas native apps require writing bytes to local folders (`path_provider`). By abstracting these operations through a `file_saver.dart` interface and conditional imports, the compiler compiles the correct platform code depending on whether the app is running in a browser or as a native app, preventing compile-time crashes.

---

### Module 4: Diagnostics, Settings, and Authentication

Maintaining high system availability in agricultural environments (which may suffer from poor network coverage) is critical. We built monitoring consoles and offline caching layers.

#### Created/Modified Files:
*   [connection_diagnostics_screen.dart](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/lib/features/admin/diagnostics/connection_diagnostics_screen.dart) *(Modified)*:
    *   **Features Added**: Refactored the UI to display live status widgets, and implemented interactive diagnostic checks:
        1.  **Auth Ping**: Tests current latency to Firebase Authentication.
        2.  **Firestore Ping**: Renders read/write latency to the Firestore database.
        3.  **Local Model Load**: Measures local TF-Lite classifier initialization response.
        4.  **Offline Cache Test**: Tests local Firestore persistence cache access latency.
    *   **Logger Output**: Prints structured logs for system-wide interactions (e.g. login attempts, database writes, and errors) in real-time via `debugPrint` for monitoring.
*   [login_screen.dart](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/lib/features/auth/login_screen.dart) *(Modified)*:
    *   **Features Added**: Improved login usability:
        1.  **Username/Email Support**: Admins and staff can log in using either their email address or their username.
        2.  **Form Validations**: Added validation warnings for short passwords or invalid emails.
        3.  **Keyboard Listeners**: Added Enter key listeners on form fields to trigger automatic submission.
        4.  **Version Footer**: Dynamic application version and build stamp footer to keep track of deployments.
*   [auth_service.dart](file:///Users/mac/Documents/GitHub/AgroGrade/agrograde_flutter/lib/core/services/auth_service.dart) *(Modified)*:
    *   **Features Added**: Refactored user creation to use a secondary Firebase app instance during registration. This prevents the administrator from being accidentally logged out of their own session when they register a new staff member.

---

## 🔒 Security Rules & Database Schemas

### Firestore Collections

1.  **`users/{uid}`**: Auth profiles containing permissions and details.
2.  **`inspections/{inspectionId}`**: Scan logs, including classifications and links to captured images.
3.  **`suppliers/{supplierId}`**: Supplier directory mapping quality rates and total scans.
4.  **`exports/{id}`**: Generated report details, base64 data, type, and dates.
5.  **`inventory/{itemId}`**: Inventory items tracking quantity and warehouse location.
6.  **`app_config/settings`**: Application variables (such as min version requirements, model version, and fruit registers).

### Security Architecture (`firestore.rules`)
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    function isAuthenticated() {
      return request.auth != null;
    }
    function isAdmin() {
      return isAuthenticated() &&
        get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    function isOwner(uid) {
      return isAuthenticated() && request.auth.uid == uid;
    }

    match /users/{uid} {
      allow read: if isAuthenticated();
      allow create: if isAdmin();
      allow update: if isOwner(uid) || isAdmin();
      allow delete: if isAdmin();
    }
    match /inspections/{inspectionId} {
      allow read: if isAuthenticated();
      allow create: if isAuthenticated() && request.resource.data.staffId == request.auth.uid;
      allow update: if isAdmin();
      allow delete: if isAdmin() || (isAuthenticated() && resource.data.staffId == request.auth.uid);
    }
    match /suppliers/{supplierId} {
      allow read: if isAuthenticated();
      allow write: if isAdmin();
    }
    match /exports/{exportId} {
      allow read, write: if isAdmin();
    }
    match /inventory/{itemId} {
      allow read: if isAuthenticated();
      allow create, update, delete: if isAdmin();
    }
  }
}
```

---

## ⚙️ How to Deploy & Verify the Application

To hand over the project, follow the setup and build instructions in these detailed guides:

1.  [General Setup & Build Guide](file:///Users/mac/Documents/GitHub/AgroGrade/document/setup-guide.md): Details release commands, keystores, and signing profiles for target platforms (Web, Android, iOS).
2.  [Firebase Migration Guide](file:///Users/mac/Documents/GitHub/AgroGrade/document/firebase_setup_migration_guide.md): Guides you through installing CLI tools, deploying security rules/indexes, and initializing the database project.

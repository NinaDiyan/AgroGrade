# AgroGrade — Project Overview

AgroGrade is an intelligent, cross-platform agricultural quality control and management application built with Flutter. It streamlines the fruit grading and inspection workflow using AI vision, providing real-time quality classification for field inspectors and a comprehensive management panel for administrators.

---

## 🚀 Key Features & Modules

### 1. Inspector (Staff) Application
* **AI Vision Viewfinder**: Custom camera interface prioritizing rear lenses with real-time digital zoom (1x, 2x, 4x quick presets and a smooth slider control).
* **Targeted Digital Crop**: A programmatic cropping module ensures the captured image is centered and scaled before sending it to the classifier, optimizing AI prediction accuracy.
* **AI Classification Engine**: Identifies fruit type, assigns a quality grade (A+, A, B, C, Defective), calculates AI confidence, and presents a summary via a premium slide-up result sheet.
* **Inspection History**: A chronological log of scans with swipe-to-refresh, status badges, and an interactive, pinch-to-zoom image viewer.

### 2. Admin Dashboard Suite
* **Executive Overview**: High-level KPI cards (Total Inspections, Quality Pass Rate, Defect Trends) alongside charts detailing scan volume and distribution.
* **Supplier Management**: A registry mapping inspections to specific farms/suppliers. Features quality score calculation (Good Rate %), inspection count tracking, active/inactive toggles, and direct supplier creation.
* **Inventory Matrix**: Live stock level tracking across multiple warehouse locations with CRUD capabilities (create, read, update, delete) and supplier association.
* **User Permissions**: Role-based access control (Admin vs. Staff) with account activation/deactivation toggles and custom warnings regarding Firebase Auth account limits.
* **System Settings**: Configurable thresholds (minimum confidence levels), AI model version targeting, maintenance modes, and supported fruit registers.
* **Diagnostics & Debug Console**: Live database ping test (Firestore & Auth connectivity) and standard output debug logging (via debugPrint) for real-time console tracing.

### 3. Reporting & Export Module
* **CSV Export**: Downloads a standard RFC 4180-compliant comma-separated value spreadsheet.
* **XLSX Export**: Formatted spreadsheet download with custom grid headers.
* **PDF Export**: Generates a print-ready PDF document including metadata, summary tables, and branding.

---

## 🛠️ Technology Stack & Libraries

* **Core Framework**: Flutter (Dart) — targeting Web/PWA, iOS, and Android.
* **State Management**: Riverpod (`flutter_riverpod`) — repository injection and reactive streams.
* **Routing**: GoRouter (`go_router`) — declarative navigation and shell layouts.
* **Database & Auth**: Firebase Authentication & Cloud Firestore.
* **Image Processing**: `image` package (for cropping) & `camera` plugin.
* **PWA Management**: Web-safe Base64 image representation fallback when native storage is unavailable.

---

## 📁 Repository Architecture

AgroGrade follows a clean feature-first architecture separated into layers:

```text
lib/
├── core/
│   ├── providers/          # Riverpod state providers
│   ├── repositories/       # Business logic / DB queries (UserRepository, etc.)
│   ├── router/             # GoRouter configuration
│   ├── services/           # Raw SDK wrappers (StorageService, AiService, etc.)
│   └── theme/              # Central color palette and text styling tokens
├── features/
│   ├── admin/              # Admin pages: overview, suppliers, inventory, users, settings, diagnostics
│   ├── auth/               # Login screen & authentication notifier
│   └── staff/              # Staff views: camera scanner, history, analytics, profile
└── shared/
    └── models/             # Data serialization classes (UserModel, InspectionModel, etc.)
```

---

## 💾 Database Schema (Firestore)

To keep database queries fast and optimize Firebase read costs, AgroGrade utilizes flat collections and denormalized fields:

```mermaid
erDiagram
    users ||--o{ inspections : inspects
    suppliers ||--o{ inspections : supplies
    suppliers ||--o{ inventory : supplies
    
    users {
        string uid PK
        string name
        string email
        string role
        boolean isActive
        timestamp createdAt
    }
    
    inspections {
        string id PK
        string staffId FK
        string staffName
        string supplierId FK
        string supplierName
        string fruit
        string grade
        string status
        float aiConfidence
        string imageUrl
        timestamp timestamp
    }
    
    suppliers {
        string id PK
        string name
        string contactEmail
        string location
        boolean isActive
        float goodRate
        int totalInspections
        timestamp createdAt
    }
    
    inventory {
        string id PK
        string fruit
        string location
        int qty
        string supplierId FK
        string supplierName
    }
```

---

## 🎨 UI/UX Design System

* **Primary Palette**: Sleek agricultural theme featuring Forest Green (`0xFF1E3A2F`), Mint (`0xFF7DD3A1`), Slate Grey (`0xFF334155`), and Warm Cream (`0xFFF4F3ED`).
* **Micro-interactions**: Subtle hover effects, smooth spring transitions, slide-up panels, and animated scanning lines.
* **Design Standards**: Full dark-mode compatibility and a clean typography hierarchy using Outfit/Inter typefaces.

---

## ⚙️ Development Guidelines

1. **Version Management**: Any code changes must accompany an increment to the build and version strings in `pubspec.yaml` and the Login Screen footer. 
   * **Current Version**: `v1.1.10 · Build 2026.05.27 22:53 (16)`
2. **Interactive Logging**: All buttons, forms, and network requests must write structured prints to the debug log console (e.g., `[UserManagementScreen] Action: "Add User" clicked.`).
3. **Async Integrity**: Always catch async errors with a `try/catch` and present clean error alerts via `ScaffoldMessenger` context instead of allowing crashes.

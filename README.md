# AgroGrade

AI-powered agricultural quality inspection system.

## Project Structure
- `/agrograde_flutter` - The unified Flutter application (covering both Admin Web Dashboard and Staff App).
- `/document` - Comprehensive documentation files including system architecture, setup guides, and database design.
- `/guidelines` - Reference guidelines and design files.

## Running the Application

To start the Flutter development server:

1. Open your terminal and navigate to the project directory:
   ```bash
   cd agrograde_flutter
   ```
2. Launch the application targeting Google Chrome or a mobile device/simulator:
   ```bash
   flutter run -d chrome
   ```
3. Log in using your credentials. The application features Role-Based Access Control (RBAC):
   - **Admin accounts** will automatically be redirected to the **Admin Dashboard Suite** (Executive Overview, Suppliers, Inventory, User Management, settings, diagnostics).
   - **Staff accounts** will automatically be redirected to the **Staff Home Screen** (Camera Scanner, Inspection History, Analytics, profile).

## 📄 Documentation Index
All detailed system documentation is organized under the [document/](file:///Users/mac/Documents/GitHub/AgroGrade/document) folder:

1. [Handover Documentation](file:///Users/mac/Documents/GitHub/AgroGrade/document/HANDOVER_DOCUMENTATION.md) — Main handover reference for the client.
2. [Project Overview](file:///Users/mac/Documents/GitHub/AgroGrade/document/project_overview.md) — Feature sets, database schema, and design patterns.
3. [Setup & Deployment Guide](file:///Users/mac/Documents/GitHub/AgroGrade/document/setup-guide.md) — Detailed build instructions for Web, Android, and iOS.
4. [Firebase Architecture Reference](file:///Users/mac/Documents/GitHub/AgroGrade/document/firebase_architecture.md) — Firestore collection schema, security rules, composite indexes, and cost optimizations.
5. [Firebase Setup & Migration Guide](file:///Users/mac/Documents/GitHub/AgroGrade/document/firebase_setup_migration_guide.md) — CLI integration and step-by-step setup walkthrough.
6. [UI Modal Component Reference](file:///Users/mac/Documents/GitHub/AgroGrade/document/ui-template.md) — Guidelines and code structures for dialogs.

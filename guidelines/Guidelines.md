# AgroGrade Development Guidelines

## 1. Version Management Rule
* **Mandatory Version Bumps**: Every single time code is modified (for feature additions, bug fixes, refactorings, or updates), you **must** update the application version in the following two files:
  1. **`agrograde_flutter/pubspec.yaml`**: Increment the version field (using standard semantic format: `major.minor.patch+build`, e.g., `1.1.1+7`).
  2. **`agrograde_flutter/lib/features/auth/login_screen.dart`**: Update the displayed version string footer inside `build(BuildContext context)` to match the new version and record the build timestamp (using format: `v[Version] · Build [Date].[BuildNumber]`, e.g., `v1.1.1 · Build 2026.05.27.7`).

## 2. Mandatory Debug Logging Rule
* **Interaction Logging**: Every button, clickable card, or interactive feature must print a debug log when triggered.
* **Format Guidelines**:
  * Use **`debugPrint()`** (from `package:flutter/foundation.dart`) instead of `print()`.
  * Use a structured namespace prefix `[ComponentName/ScreenName]` so logs can be easily filtered in the console.
  * Log both the trigger action and the result (success or failure).
  * *Example logs*:
    * `debugPrint('[ExportReportDialog] Action: User clicked "Export CSV" button.');`
    * `debugPrint('[FileSaver] Success: Report successfully saved. Filename: agrograde_report_xxx.csv');`
    * `debugPrint('[LoginScreen] Error: Sign-in failed. Message: Wrong Password.');`

# AgroGrade — Firebase Backend Architecture

> **Version**: 2.0 · Production-Ready MVP
> **Target**: University showcase, hackathon demo, future commercialization

---

## 1. Firestore Collection Schema

### Collection Map

```
├── users/{uid}                          # Auth-linked user profiles
├── inspections/{inspectionId}           # All inspection records (flat)
├── suppliers/{supplierId}               # Supplier registry
├── exports/{id}                         # Generated report metadata (and base64 contents)
├── inventory/{itemId}                   # Stock level tracking matrix
└── app_config/settings                  # App-level config (single doc)
```

> [!IMPORTANT]
> **Why flat collections (no subcollections)?**
> - Simpler queries across all inspections (admin dashboard)
> - Easier composite indexes
> - Lower Firestore read costs (no collection group queries needed)
> - Subcollections only make sense at 10K+ docs per user — AgroGrade won't hit that in MVP

---

### 1.1 `users/{uid}`

```json
{
  "name": "Ahmad Razif",
  "email": "razif@agrograde.io",
  "role": "staff",
  "assignedSite": "Selangor Hub",
  "avatarUrl": null,
  "isActive": true,
  "createdAt": "Timestamp",
  "lastLoginAt": "Timestamp",
  "totalInspections": 47,
  "todayInspections": 5
}
```

**Design decisions:**
- `uid` = Firebase Auth UID (document ID)
- Denormalized `totalInspections` counters avoid expensive aggregation queries
- Counters updated via atomic `FieldValue.increment()` on each inspection save

---

### 1.2 `inspections/{inspectionId}`

```json
{
  "staffId": "uid_abc123",
  "staffName": "Ahmad Razif",
  "supplierId": "sup_001",
  "supplierName": "OrchardPro Farms",
  "fruit": "Apple",
  "grade": "A+",
  "status": "Good",
  "aiConfidence": 0.97,
  "imageUrl": "https://firebasestorage.../inspections/uid_abc123/insp_001.jpg",
  "aiModelVersion": "v1.0-tflite",
  "notes": "",
  "batchId": null,
  "timestamp": "Timestamp",
  "createdAt": "Timestamp"
}
```

**Design decisions:**
- `staffName` and `supplierName` are **denormalized** (copied at write time) to avoid extra reads
- `aiModelVersion` tracks which AI model produced the classification (critical for retraining)
- `batchId` is nullable — future feature for grouping inspections by delivery batch

---

### 1.3 `suppliers/{supplierId}`

```json
{
  "name": "OrchardPro Farms",
  "contactEmail": "contact@orchardpro.com",
  "phone": "+60123456789",
  "location": "Selangor, MY",
  "isActive": true,
  "goodRate": 0.95,
  "totalInspections": 120,
  "lastInspectionAt": "Timestamp",
  "createdAt": "Timestamp"
}
```

---

### 1.4 `inventory/{itemId}`

```json
{
  "fruit": "Apple",
  "location": "Warehouse A",
  "qty": 150,
  "supplierId": "sup_1",
  "supplierName": "OrchardPro Farms"
}
```

---

### 1.5 `app_config/settings` (Single Document)

```json
{
  "aiModelVersion": "v1.0-tflite",
  "maintenanceMode": false,
  "minAppVersion": "1.0.0",
  "gradeThresholds": { "aPlus": 0.95, "a": 0.85, "b": 0.70 },
  "supportedFruits": ["apple", "orange", "banana", "mango", "grape"]
}
```

---

## 2. Firestore Security Rules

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
      allow create: if isAuthenticated()
        && request.resource.data.staffId == request.auth.uid;
      allow update: if isAdmin();
      allow delete: if isAdmin() || (isAuthenticated() && resource.data.staffId == request.auth.uid);
    }
    match /suppliers/{supplierId} {
      allow read: if isAuthenticated();
      allow write: if isAdmin();
    }
    match /app_config/{docId} {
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

## 3. Firestore Indexes

```
inspections:
  - staffId ASC, timestamp DESC          # Staff history screen
  - supplierId ASC, timestamp DESC       # Supplier drill-down
  - timestamp DESC                       # Admin: all inspections
  - status ASC, timestamp DESC           # Filter by status

users:
  - role ASC, name ASC                   # Admin: list staff

suppliers:
  - name ASC                             # Alphabetical listing
```

---

## 4. Repository Pattern Architecture

### Target Folder Structure

```
lib/
├── core/
│   ├── router/app_router.dart
│   ├── services/                        # Low-level Firebase wrappers
│   │   ├── ai_service.dart              # EXISTS
│   │   ├── auth_service.dart            # EXISTS — keep
│   │   ├── firestore_service.dart       # EXISTS — keep isFirebaseAvailable
│   │   └── storage_service.dart         # EXISTS — enhance for web
│   ├── repositories/                    # NEW — business logic layer
│   │   ├── inspection_repository.dart
│   │   ├── supplier_repository.dart
│   │   └── user_repository.dart
│   ├── providers/                       # NEW — Riverpod providers
│   │   ├── inspection_providers.dart
│   │   ├── supplier_providers.dart
│   │   └── user_providers.dart
│   └── theme/app_theme.dart
├── features/                            # EXISTS — unchanged
└── shared/models/                       # EXISTS — enhance models
```

> [!NOTE]
> **Service** = raw Firebase SDK calls | **Repository** = business logic + mock fallback + error handling | **Provider** = Riverpod state for UI

---

## 5. Key Repository Implementation

### `inspection_repository.dart`

```dart
class InspectionRepository {
  final FirebaseFirestore _firestore;
  final bool _isFirebaseAvailable;

  InspectionRepository({required bool isFirebaseAvailable})
      : _firestore = FirebaseFirestore.instance,
        _isFirebaseAvailable = isFirebaseAvailable;

  static final List<InspectionModel> _mockInspections = [/* existing mocks */];

  Stream<List<InspectionModel>> watchByStaff(String staffId, {int limit = 50}) {
    if (!_isFirebaseAvailable) {
      return Stream.value(_mockInspections.where((x) => x.staffId == staffId).toList());
    }
    return _firestore.collection('inspections')
        .where('staffId', isEqualTo: staffId)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((s) => s.docs.map(InspectionModel.fromFirestore).toList());
  }

  Future<String> addInspection(InspectionModel inspection) async {
    if (!_isFirebaseAvailable) {
      _mockInspections.insert(0, inspection);
      return inspection.id;
    }
    final docRef = await _firestore.collection('inspections').add(inspection.toMap());
    // Atomic counter updates
    final batch = _firestore.batch();
    batch.update(
      _firestore.collection('users').doc(inspection.staffId),
      {'totalInspections': FieldValue.increment(1)},
    );
    await batch.commit();
    return docRef.id;
  }
}
```

---

## 6. Riverpod Providers

```dart
// inspection_providers.dart
final inspectionRepoProvider = Provider<InspectionRepository>((ref) {
  return InspectionRepository(isFirebaseAvailable: FirestoreService.isFirebaseAvailable);
});

final staffInspectionsProvider = StreamProvider<List<InspectionModel>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value([]);
  return ref.read(inspectionRepoProvider).watchByStaff(user.uid);
});

final allInspectionsProvider = StreamProvider<List<InspectionModel>>((ref) {
  return ref.read(inspectionRepoProvider).watchAll();
});

final todayCountsProvider = FutureProvider<Map<String, int>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return {'total': 0, 'good': 0, 'defective': 0};
  return ref.read(inspectionRepoProvider).todayCounts(user.uid);
});
```

---

## 7. Enhanced Storage Service (Web-Safe)

```dart
class StorageService {
  static Future<String> uploadInspectionImage({
    required String uid,
    required String inspectionId,
    required Uint8List imageBytes,
  }) async {
    if (kIsWeb) {
      return 'data:image/jpeg;base64,${base64Encode(imageBytes)}';
    }
    final ref = FirebaseStorage.instance
        .ref().child('inspections/$uid/$inspectionId.jpg');
    await ref.putData(imageBytes, SettableMetadata(contentType: 'image/jpeg'));
    return ref.getDownloadURL();
  }
}
```

---

## 8. AI Inspection Data Flow

```
Staff taps capture → CameraScreen.takePicture()
  → Digital crop if zoomed
  → AiService.classifyBytes(bytes) → FruitClassification
  → Show ResultSheet with image preview
  → Staff taps "Save"
  → StorageService.uploadInspectionImage(bytes) → imageUrl
  → InspectionRepository.addInspection(model)
    → Firestore: add inspection doc
    → Firestore: batch update user/supplier counters
  → Navigate to History
```

---

## 9. Error Handling Strategy

```dart
class AppException implements Exception {
  final String message;
  final String? code;
  const AppException(this.message, {this.code});
}

// In repositories: wrap Firebase calls in try/catch
// In UI: catch AppException → show SnackBar with e.message
```

---

## 10. Offline Support

Firestore has **built-in offline persistence** on mobile. Configure in `main.dart`:

```dart
FirebaseFirestore.instance.settings = const Settings(
  persistenceEnabled: true,
  cacheSizeBytes: 50 * 1024 * 1024, // 50MB
);
```

---

## 11. Cost Optimization

| Strategy | Impact |
|----------|--------|
| Denormalized counters | Avoids aggregation queries |
| `.limit()` on all queries | Caps reads per screen |
| Stream listeners (not polling) | 1 read per change |
| Base64 on web (skip Storage) | $0 Storage for PWA |
| Batch writes for counters | 1 operation vs 3 |

**Estimated cost at MVP (< 100 users):** $0–$3/month (within free tier)

---

## 12. Implementation Order

| Phase | Tasks | Priority |
|-------|-------|----------|
| **1. Firebase Setup** | `flutterfire configure`, deploy security rules, create indexes, seed data | 🔴 Do First |
| **2. Repositories** | Create `InspectionRepository`, `SupplierRepository`, `UserRepository` | 🟡 Refactor |
| **3. Providers** | Create Riverpod providers, migrate screens to use them | 🟡 Refactor |
| **4. Storage** | Enhance `StorageService` with `Uint8List` API | 🟢 Quick Win |
| **5. Polish** | Error handling, offline config, `app_config` doc | 🟢 Polish |

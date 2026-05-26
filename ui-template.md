# UI Component Reference: Modal Forms

This document serves as the official UI component reference and template for all modal forms in the AgroGrade system. All future modal forms added or modified must adhere to this standard layout, styling, and design token configuration.

---

## 1. Modal Structure

Every modal form must be built with the following visual structure:

*   **Main Container**: White card with `16px` rounded corners (`borderRadius: BorderRadius.circular(16)`).
*   **Dismiss Icon**: A square close button (`×`) in the top-right corner (`Icons.close_rounded`) inside an ink-well / click container for easy dismissal.
*   **Header**:
    *   **Circular Icon**: A circle container on the left with a size of `52px` (or `44px` with corresponding padding), colored in primary dark green (`#1a3c34`), hosting a white icon representing the form's theme.
    *   **Title & Subtitle**: A column containing a bold title (`fontWeight: FontWeight.bold`) and a gray helper subtitle to explain the form's purpose.
*   **Field Row**:
    *   **Left-side Badge**: A small square icon badge (`42x42px` or similar aspect ratio) with `8px` rounded corners, background color set to light green (`#e8f0ee`), and icon color set to dark green (`#1a3c34`).
    *   **Right-side Input/Dropdown**: Form inputs or selection dropdowns utilizing custom field decorations with persistent floating labels (`floatingLabelBehavior: FloatingLabelBehavior.always`).
*   **Status Toggle Card**:
    *   Located directly below the input fields.
    *   Features a custom card wrapper with a thin border.
    *   A column containing the status label and descriptions on the left, and a `Switch` toggle on the right.
*   **Footer**:
    *   **Cancel Button**: An outlined button styled with a close (`✕`) icon.
    *   **Save/Create Button**: A filled primary button styled with a save/confirm icon, using the primary dark green background.
    *   Both buttons placed side-by-side inside a padded horizontal row.

---

## 2. Design Tokens & Colors

Use these exact hex codes for modal form styling:

*   **Primary Dark Green**: `#1a3c34` (represented by `AppColors.forest` in Dart code)
*   **Icon Badge Background**: `#e8f0ee` (represented by `AppColors.forest.withOpacity(0.08)` or `withValues(...)` in Dart code)
*   **Input / Field Background**: `#f3f4f3` (represented by `#F3F4F6` or `#F9FAFB` for toggle containers)

---

## 3. Supported Field Types

1.  **Text Input**: Standard input fields for titles, names, quantities, etc.
2.  **Email Input**: Standard email verification fields with matching RegExp validations.
3.  **Dropdown / Select**: Dropdowns containing predefined items (e.g., states or warehouses) styled with a dropdown fill color.
4.  **Toggle (Active Status)**: Switch list tiles or switches wrapped in custom containers.

---

## 4. Standard Rules & Behaviors

*   **Required Fields**: Labels for fields that are required must append an asterisk (`*`).
*   **Default State**: Active status toggles must default to `on` (Active) when registering new entities.
*   **Dismissal**: Clicking "Cancel" or the close button (`×`) must close the modal immediately without persisting any unsaved state changes.
*   **Submission**: The primary button triggers validation and submits/saves the form payload.

---

## 5. UI Code Implementation Example (Dart / Flutter)

Below is the structured layout code used to instantiate these dialog patterns:

```dart
AlertDialog(
  backgroundColor: Colors.white,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  titlePadding: const EdgeInsets.only(left: 24, right: 16, top: 16, bottom: 8),
  contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
  title: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Color(0xFF1A3C34),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.local_shipping_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Title Name', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('Helper subtitle description', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ],
      ),
      InkWell(
        onTap: () => Navigator.pop(context),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.close_rounded, size: 20),
        ),
      ),
    ],
  ),
  content: SingleChildScrollView(
    child: Column(
      children: [
        // Form field row with badge
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F0EE),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.business, color: Color(0xFF1A3C34)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: TextFormField(
                decoration: InputDecoration(
                  labelText: 'Field Label *',
                  hintText: 'Enter value',
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  ),
  actions: [
    Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
            label: const Text('Cancel'),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _submit(),
            icon: const Icon(Icons.save),
            label: const Text('Save'),
          ),
        ),
      ],
    ),
  ],
);
```

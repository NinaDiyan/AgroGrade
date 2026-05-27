import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/auth_service.dart';
import '../../../shared/models/user_model.dart';
import '../../../core/providers/user_providers.dart';

class UserManagementScreen extends ConsumerWidget {
  const UserManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(allUsersProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 600;
              return Wrap(
                spacing: 16,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'User Permissions',
                        style: AppTextStyles.headlineMedium.copyWith(
                          color: AppColors.adminText,
                        ),
                      ),
                      Text(
                        'Manage all user accounts',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.adminTextMuted,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(
                    width: isCompact ? double.infinity : null,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        debugPrint(
                          '[UserManagementScreen] Action: "Add User" button clicked.',
                        );
                        _showAddStaffDialog(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.forest,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        minimumSize: Size.zero,
                      ),
                      icon: const Icon(Icons.person_add_rounded, size: 16),
                      label: const Text('Add User'),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          usersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) =>
                Center(child: Text('Error loading accounts: $err')),
            data: (users) {
              if (users.isEmpty) return _EmptyState();
              return LayoutBuilder(
                builder: (context, constraints) {
                  // Responsive columns: 1 on mobile, 2 on tablet, 3 on desktop
                  final width = constraints.maxWidth;
                  final crossAxisCount = width >= 900
                      ? 3
                      : (width >= 550 ? 2 : 1);
                  final cardWidth =
                      (width - (crossAxisCount - 1) * 16) / crossAxisCount;

                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: users
                        .map(
                          (user) => SizedBox(
                            width: cardWidth,
                            child: _UserGalleryCard(user: user),
                          ),
                        )
                        .toList(),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  void _showAddStaffDialog(BuildContext context) {
    showDialog(context: context, builder: (_) => const _AddStaffDialog());
  }
}

// ── Shared decoration builders for forms ──────────────────────────────────────

InputDecoration _buildDialogFieldDecoration({
  required String label,
  required String placeholder,
}) {
  return InputDecoration(
    labelText: label,
    hintText: placeholder,
    labelStyle: const TextStyle(color: AppColors.adminTextMuted, fontSize: 13),
    hintStyle: const TextStyle(color: AppColors.adminTextFaint, fontSize: 14),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    floatingLabelBehavior: FloatingLabelBehavior.always,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.adminBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.adminBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.forest, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.error),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.error, width: 1.5),
    ),
  );
}

Widget _buildFormRow({required IconData icon, required Widget child}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F0EE),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: const Color(0xFF1A3C34), size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(child: child),
      ],
    ),
  );
}

// ── User Gallery Card ────────────────────────────────────────────────────────

class _UserGalleryCard extends ConsumerWidget {
  final UserModel user;
  const _UserGalleryCard({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = user.role == UserRole.admin;
    final roleColor = isAdmin ? const Color(0xFF1D4ED8) : AppColors.forest;
    final roleBgColor = isAdmin ? const Color(0xFFDBEAFE) : AppColors.mintLight;
    final statusColor = user.isActive
        ? const Color(0xFF065F46)
        : const Color(0xFF991B1B);
    final statusBgColor = user.isActive
        ? AppColors.successLight
        : const Color(0xFFFEE2E2);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adminBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Top section: avatar + info ──────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: Column(
              children: [
                // Avatar
                CircleAvatar(
                  radius: 32,
                  backgroundColor: roleColor,
                  child: Text(
                    user.initials,
                    style: AppTextStyles.headlineMedium.copyWith(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                // Name
                Text(
                  user.name,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.adminText,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                // Email
                Text(
                  user.email,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.adminTextMuted,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                // Role + Status badges
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: roleBgColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        user.role.name.toUpperCase(),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: roleColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusBgColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            user.isActive ? 'Active' : 'Inactive',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: statusColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // ── Divider ────────────────────────────────────────────
          Container(height: 1, color: AppColors.adminBorder),
          // ── Action buttons row ─────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () {
                      debugPrint(
                        '[UserManagementScreen/UserCard] Action: "Edit" clicked for user: ${user.name} (${user.uid})',
                      );
                      showDialog(
                        context: context,
                        builder: (_) => _EditUserDialog(user: user),
                      );
                    },
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: const Text('Edit', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.adminTextMuted,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                Container(width: 1, height: 24, color: AppColors.adminBorder),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () async {
                      final newStatus = !user.isActive;
                      debugPrint(
                        '[UserManagementScreen/UserCard] Action: "Toggle Active Status" clicked for user: ${user.name} (${user.uid}) to $newStatus',
                      );
                      try {
                        await AuthService.setStaffActive(
                          user.uid,
                          isActive: newStatus,
                        );
                        debugPrint(
                          '[UserManagementScreen/UserCard] Success: Status toggled to $newStatus.',
                        );
                      } catch (e) {
                        debugPrint(
                          '[UserManagementScreen/UserCard] Error toggling status: $e',
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: $e'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      }
                    },
                    icon: Icon(
                      user.isActive
                          ? Icons.block_rounded
                          : Icons.check_circle_outline,
                      size: 15,
                    ),
                    label: Text(
                      user.isActive ? 'Deactivate' : 'Activate',
                      style: const TextStyle(fontSize: 12),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: user.isActive
                          ? const Color(0xFFDC2626)
                          : const Color(0xFF065F46),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                Container(width: 1, height: 24, color: AppColors.adminBorder),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () {
                      debugPrint(
                        '[UserManagementScreen/UserCard] Action: "Delete" clicked for user: ${user.name} (${user.uid})',
                      );
                      _confirmDelete(context, ref);
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 15),
                    label: const Text('Delete', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFDC2626),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete User?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to delete "${user.name}"? This action cannot be undone.',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFB91C1C),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Firebase Auth Requirement',
                        style: TextStyle(
                          color: const Color(0xFF991B1B),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Deleting a user only removes their Firestore database profile. '
                    'To completely delete the account and reuse their email (${user.email}), you MUST also manually delete this user from your Firebase Console under the "Authentication" tab.',
                    style: const TextStyle(
                      color: Color(0xFF7F1D1D),
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              debugPrint(
                '[UserManagementScreen/DeleteDialog] Action: Cancel clicked.',
              );
              Navigator.pop(dialogContext);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              debugPrint(
                '[UserManagementScreen/DeleteDialog] Action: Delete clicked for user: ${user.name} (${user.uid})',
              );
              try {
                await ref.read(userRepoProvider).delete(user.uid);
                debugPrint(
                  '[UserManagementScreen/DeleteDialog] Success: User ${user.uid} deleted.',
                );
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
              } catch (e) {
                debugPrint(
                  '[UserManagementScreen/DeleteDialog] Error deleting user: $e',
                );
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// ── Edit User Dialog ─────────────────────────────────────────────────────────

class _EditUserDialog extends ConsumerStatefulWidget {
  final UserModel user;
  const _EditUserDialog({required this.user});

  @override
  ConsumerState<_EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends ConsumerState<_EditUserDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late UserRole _selectedRole;
  late bool _isActive;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user.name);
    _selectedRole = widget.user.role;
    _isActive = widget.user.isActive;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    titlePadding: const EdgeInsets.only(
      left: 24,
      right: 16,
      top: 16,
      bottom: 8,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
    title: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.forest,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.manage_accounts_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Edit User Account',
                      style: TextStyle(
                        color: AppColors.adminText,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Update user role and status details',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.adminTextMuted,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: () => Navigator.pop(context),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.close_rounded,
              color: AppColors.adminText,
              size: 20,
            ),
          ),
        ),
      ],
    ),
    content: Container(
      width: double.maxFinite,
      constraints: const BoxConstraints(maxWidth: 420),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              _buildFormRow(
                icon: Icons.person_rounded,
                child: TextFormField(
                  controller: _nameCtrl,
                  decoration: _buildDialogFieldDecoration(
                    label: 'Username *',
                    placeholder: 'Enter username',
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.adminText,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty)
                      return 'Please enter username';
                    return null;
                  },
                ),
              ),
              _buildFormRow(
                icon: Icons.email,
                child: TextFormField(
                  initialValue: widget.user.email,
                  enabled: false,
                  decoration: _buildDialogFieldDecoration(
                    label: 'Email Address',
                    placeholder: '',
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.adminTextMuted,
                  ),
                ),
              ),
              _buildFormRow(
                icon: Icons.security,
                child: DropdownButtonFormField<UserRole>(
                  value: _selectedRole,
                  decoration: _buildDialogFieldDecoration(
                    label: 'System Role *',
                    placeholder: 'Select role',
                  ),
                  dropdownColor: Colors.white,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.adminText,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: UserRole.admin,
                      child: Text('Admin'),
                    ),
                    DropdownMenuItem(
                      value: UserRole.staff,
                      child: Text('Staff'),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedRole = val);
                  },
                ),
              ),

              const SizedBox(height: 4),

              // Status Toggle Card
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  border: Border.all(color: AppColors.adminBorder),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Active Status',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.adminText,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Deactivated users cannot log into the system.',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.adminTextMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _isActive,
                      activeColor: AppColors.forest,
                      onChanged: (val) => setState(() => _isActive = val),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    ),
    actions: [
      Padding(
        padding: const EdgeInsets.only(left: 24, right: 24, bottom: 20),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, size: 18),
                label: const Text(
                  'Cancel',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.forest,
                  side: const BorderSide(color: AppColors.forest),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _loading ? null : _submit,
                icon: _loading
                    ? const SizedBox.shrink()
                    : const Icon(Icons.save_rounded, size: 18),
                label: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Save Changes',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.forest,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    debugPrint(
      '[UserManagementScreen/EditUserDialog] Action: Saving user changes for ${widget.user.uid}',
    );
    try {
      final repo = ref.read(userRepoProvider);
      await repo.update(widget.user.uid, {
        'name': _nameCtrl.text.trim(),
        'name_lowercase': _nameCtrl.text.trim().toLowerCase(),
        'role': _selectedRole.name,
        'isActive': _isActive,
      });
      debugPrint(
        '[UserManagementScreen/EditUserDialog] Success: User details updated.',
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      debugPrint('[UserManagementScreen/EditUserDialog] Error: $e');
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
    }
    if (mounted) setState(() => _loading = false);
  }
}

// ── Add Staff Dialog ─────────────────────────────────────────────────────────

class _AddStaffDialog extends StatefulWidget {
  const _AddStaffDialog();

  @override
  State<_AddStaffDialog> createState() => _AddStaffDialogState();
}

class _AddStaffDialogState extends State<_AddStaffDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  UserRole _selectedRole = UserRole.staff;
  bool _isActive = true;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    titlePadding: const EdgeInsets.only(
      left: 24,
      right: 16,
      top: 16,
      bottom: 8,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
    title: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.forest,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.group_add, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Add User Account',
                      style: TextStyle(
                        color: AppColors.adminText,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Create a new system user profile',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.adminTextMuted,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: () => Navigator.pop(context),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.close_rounded,
              color: AppColors.adminText,
              size: 20,
            ),
          ),
        ),
      ],
    ),
    content: Container(
      width: double.maxFinite,
      constraints: const BoxConstraints(maxWidth: 420),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              _buildFormRow(
                icon: Icons.person_rounded,
                child: TextFormField(
                  controller: _name,
                  decoration: _buildDialogFieldDecoration(
                    label: 'Username *',
                    placeholder: 'Enter username',
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.adminText,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty)
                      return 'Please enter username';
                    return null;
                  },
                ),
              ),
              _buildFormRow(
                icon: Icons.email,
                child: TextFormField(
                  controller: _email,
                  decoration: _buildDialogFieldDecoration(
                    label: 'Email Address *',
                    placeholder: 'Enter email address',
                  ),
                  keyboardType: TextInputType.emailAddress,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.adminText,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty)
                      return 'Please enter email';
                    final regex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
                    if (!regex.hasMatch(val.trim()))
                      return 'Please enter a valid email';
                    return null;
                  },
                ),
              ),
              _buildFormRow(
                icon: Icons.lock_rounded,
                child: TextFormField(
                  controller: _pass,
                  obscureText: true,
                  decoration: _buildDialogFieldDecoration(
                    label: 'Password *',
                    placeholder: 'Minimum 6 characters',
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.adminText,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty)
                      return 'Please enter password';
                    if (val.trim().length < 6)
                      return 'Password must be at least 6 characters';
                    return null;
                  },
                ),
              ),
              _buildFormRow(
                icon: Icons.security,
                child: DropdownButtonFormField<UserRole>(
                  value: _selectedRole,
                  decoration: _buildDialogFieldDecoration(
                    label: 'System Role *',
                    placeholder: 'Select role',
                  ),
                  dropdownColor: Colors.white,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.adminText,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: UserRole.admin,
                      child: Text('Admin'),
                    ),
                    DropdownMenuItem(
                      value: UserRole.staff,
                      child: Text('Staff'),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedRole = val);
                  },
                ),
              ),

              const SizedBox(height: 4),

              // Status Toggle Card
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  border: Border.all(color: AppColors.adminBorder),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Active Status',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.adminText,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'New accounts are active by default.',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.adminTextMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _isActive,
                      activeColor: AppColors.forest,
                      onChanged: (val) => setState(() => _isActive = val),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    ),
    actions: [
      Padding(
        padding: const EdgeInsets.only(left: 24, right: 24, bottom: 20),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, size: 18),
                label: const Text(
                  'Cancel',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.forest,
                  side: const BorderSide(color: AppColors.forest),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _loading ? null : _submit,
                icon: _loading
                    ? const SizedBox.shrink()
                    : const Icon(Icons.arrow_forward_rounded, size: 18),
                label: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Create User',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.forest,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    debugPrint(
      '[UserManagementScreen/AddStaffDialog] Action: Creating staff account for ${_email.text.trim()}',
    );
    try {
      await AuthService.createStaffAccount(
        name: _name.text.trim(),
        email: _email.text.trim(),
        password: _pass.text.trim(),
        role: _selectedRole,
        isActive: _isActive,
      );
      debugPrint(
        '[UserManagementScreen/AddStaffDialog] Success: Staff account created.',
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      debugPrint('[UserManagementScreen/AddStaffDialog] Error: $e');
      if (mounted) {
        String errorMessage = 'Error: $e';
        if (e.toString().contains('email-already-in-use')) {
          errorMessage =
              'This email is already in use by another account in Firebase Authentication. '
              'If you previously deleted this user, you must also manually delete their record from the Firebase Console (Authentication tab) before you can recreate it.';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
    if (mounted) setState(() => _loading = false);
  }
}

// ── Empty State ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      children: [
        const SizedBox(height: 48),
        Icon(
          Icons.group_outlined,
          size: 64,
          color: AppColors.adminTextFaint.withValues(alpha: 0.5),
        ),
        const SizedBox(height: 16),
        Text(
          'No user accounts yet',
          style: AppTextStyles.titleMedium.copyWith(
            color: AppColors.adminTextMuted,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Click "Add User" to create the first account.',
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.adminTextFaint,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

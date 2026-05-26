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
                      Text('User Permissions', style: AppTextStyles.headlineMedium.copyWith(color: AppColors.adminText)),
                      Text('Manage all user accounts', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
                    ],
                  ),
                  SizedBox(
                    width: isCompact ? double.infinity : null,
                    child: ElevatedButton.icon(
                      onPressed: () => _showAddStaffDialog(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.forest, foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        minimumSize: Size.zero,
                      ),
                      icon: const Icon(Icons.person_add_rounded, size: 16),
                      label: const Text('Add User'),
                    ),
                  ),
                ],
              );
            }
          ),
          const SizedBox(height: 20),
          usersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error loading accounts: $err')),
            data: (users) {
              if (users.isEmpty) return _EmptyState();
              return Column(
                children: users.asMap().entries.map((e) => _UserCard(index: e.key + 1, user: e.value)).toList(),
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

// ── Shared decoration builder for standardizing form inputs ─────────────────

InputDecoration _buildStandardDecoration({
  required String label,
  required String placeholder,
  required IconData prefixIcon,
}) {
  return InputDecoration(
    labelText: label,
    hintText: placeholder,
    prefixIcon: Icon(prefixIcon, color: AppColors.forest, size: 20),
    labelStyle: const TextStyle(color: AppColors.adminTextMuted),
    hintStyle: const TextStyle(color: AppColors.adminTextFaint),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
      borderSide: const BorderSide(color: AppColors.forest, width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.error, width: 1),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.error, width: 2),
    ),
  );
}

// ── User Card ────────────────────────────────────────────────────────────────

class _UserCard extends ConsumerWidget {
  final int index;
  final UserModel user;
  const _UserCard({required this.index, required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.adminBorder)),
        child: Row(
          children: [
            Container(
              width: 36, height: 36,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(color: AppColors.adminBg, borderRadius: BorderRadius.circular(8)),
              child: Center(
                child: Text(
                  '#$index',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.adminTextMuted, fontSize: 13),
                ),
              ),
            ),
            CircleAvatar(
              radius: 22,
              backgroundColor: user.role == UserRole.admin ? const Color(0xFF1D4ED8) : AppColors.forest,
              child: Text(user.initials, style: AppTextStyles.titleMedium.copyWith(color: Colors.white)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.name, style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminText)),
                  Text(user.email, style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: user.role == UserRole.admin ? const Color(0xFFDBEAFE) : AppColors.mintLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      user.role.name.toUpperCase(),
                      style: AppTextStyles.labelSmall.copyWith(
                        color: user.role == UserRole.admin ? const Color(0xFF1D4ED8) : AppColors.forest,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: user.isActive ? AppColors.successLight : const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(user.isActive ? 'Active' : 'Inactive',
                      style: AppTextStyles.labelSmall.copyWith(
                          color: user.isActive ? const Color(0xFF065F46) : const Color(0xFF991B1B))),
                ),
              ],
            ),
            const SizedBox(width: 8),
            _UserActionMenu(user: user),
          ],
        ),
      );
}

// ── User Action Menu (Edit / Toggle Active / Delete) ─────────────────────────

class _UserActionMenu extends ConsumerWidget {
  final UserModel user;
  const _UserActionMenu({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert_rounded, color: AppColors.adminTextMuted),
        onSelected: (val) {
          if (val == 'edit') {
            showDialog(context: context, builder: (_) => _EditUserDialog(user: user));
          } else if (val == 'toggle') {
            AuthService.setStaffActive(user.uid, isActive: !user.isActive);
          } else if (val == 'delete') {
            _confirmDelete(context, ref);
          }
        },
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, size: 16), SizedBox(width: 8), Text('Edit')])),
          PopupMenuItem(value: 'toggle', child: Row(children: [Icon(user.isActive ? Icons.block_rounded : Icons.check_circle_outline, size: 16), const SizedBox(width: 8), Text(user.isActive ? 'Deactivate' : 'Activate')])),
          const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFDC2626)), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Color(0xFFDC2626)))])),
        ],
      );

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete User?'),
        content: Text('Are you sure you want to delete "${user.name}"?\n\nNote: This removes the Firestore profile. The Firebase Auth account may still exist.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              ref.read(userRepoProvider).delete(user.uid);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white),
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
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user.name);
    _selectedRole = widget.user.role;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Edit User', style: AppTextStyles.titleLarge.copyWith(color: AppColors.adminText)),
        content: SizedBox(
          width: 380,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: _buildStandardDecoration(
                    label: 'Username',
                    placeholder: 'e.g. ahmad',
                    prefixIcon: Icons.person_rounded,
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Please enter username';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  initialValue: widget.user.email,
                  enabled: false,
                  decoration: _buildStandardDecoration(
                    label: 'Email Address',
                    placeholder: '',
                    prefixIcon: Icons.email_rounded,
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminTextMuted),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<UserRole>(
                  value: _selectedRole,
                  decoration: _buildStandardDecoration(
                    label: 'System Role',
                    placeholder: 'Select user role',
                    prefixIcon: Icons.shield_rounded,
                  ),
                  dropdownColor: Colors.white,
                  items: const [
                    DropdownMenuItem(value: UserRole.admin, child: Text('Admin')),
                    DropdownMenuItem(value: UserRole.staff, child: Text('Staff')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedRole = val);
                  },
                  style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText),
                ),
              ],
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 12, right: 12, bottom: 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.adminTextMuted,
                      side: const BorderSide(color: AppColors.adminBorder),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _loading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.forest,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      elevation: 0,
                    ),
                    child: _loading
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Save', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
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
    try {
      final repo = ref.read(userRepoProvider);
      await repo.update(widget.user.uid, {
        'name': _nameCtrl.text.trim(),
        'name_lowercase': _nameCtrl.text.trim().toLowerCase(),
        'role': _selectedRole.name,
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error));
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Add User Account', style: AppTextStyles.titleLarge.copyWith(color: AppColors.adminText)),
        content: SizedBox(
          width: 380,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _name,
                    decoration: _buildStandardDecoration(
                      label: 'Username',
                      placeholder: 'e.g. ahmad',
                      prefixIcon: Icons.person_rounded,
                    ),
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) return 'Please enter username';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _email,
                    decoration: _buildStandardDecoration(
                      label: 'Email Address',
                      placeholder: 'e.g. user@agrograde.com',
                      prefixIcon: Icons.email_rounded,
                    ),
                    keyboardType: TextInputType.emailAddress,
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) return 'Please enter email';
                      final regex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
                      if (!regex.hasMatch(val.trim())) return 'Please enter a valid email';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _pass,
                    obscureText: true,
                    decoration: _buildStandardDecoration(
                      label: 'Password',
                      placeholder: 'Minimum 6 characters',
                      prefixIcon: Icons.lock_rounded,
                    ),
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) return 'Please enter password';
                      if (val.trim().length < 6) return 'Password must be at least 6 characters';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<UserRole>(
                    value: _selectedRole,
                    decoration: _buildStandardDecoration(
                      label: 'System Role',
                      placeholder: 'Select role',
                      prefixIcon: Icons.shield_rounded,
                    ),
                    dropdownColor: Colors.white,
                    items: const [
                      DropdownMenuItem(value: UserRole.admin, child: Text('Admin')),
                      DropdownMenuItem(value: UserRole.staff, child: Text('Staff')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedRole = val);
                    },
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 12, right: 12, bottom: 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.adminTextMuted,
                      side: const BorderSide(color: AppColors.adminBorder),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _loading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.forest,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      elevation: 0,
                    ),
                    child: _loading
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Create', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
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
    try {
      await AuthService.createStaffAccount(
        name: _name.text.trim(),
        email: _email.text.trim(),
        password: _pass.text.trim(),
        role: _selectedRole,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error));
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
            Icon(Icons.group_outlined, size: 64, color: AppColors.adminTextFaint.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text('No user accounts yet', style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminTextMuted)),
            const SizedBox(height: 8),
            Text('Click "Add User" to create the first account.', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextFaint), textAlign: TextAlign.center),
          ],
        ),
      );
}

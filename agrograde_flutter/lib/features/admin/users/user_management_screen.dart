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
    final staffListAsync = ref.watch(staffListProvider);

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
                      Text('Manage inspector accounts', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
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
                      label: const Text('Add Staff'),
                    ),
                  ),
                ],
              );
            }
          ),
          const SizedBox(height: 20),
          staffListAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error loading staff accounts: $err')),
            data: (users) {
              if (users.isEmpty) return _EmptyState();
              return Column(children: users.map((u) => _UserCard(user: u)).toList());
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

class _UserCard extends StatelessWidget {
  final UserModel user;
  const _UserCard({required this.user});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.adminBorder)),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.forest,
              child: Text(user.initials, style: AppTextStyles.titleMedium.copyWith(color: AppColors.mint)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.name, style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminText)),
                  Text(user.email, style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
                  Text('Role: ${user.role.name.toUpperCase()}', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextFaint, fontSize: 10)),
                ],
              ),
            ),
            Column(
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
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () => AuthService.setStaffActive(user.uid, isActive: !user.isActive),
                  child: Text(user.isActive ? 'Deactivate' : 'Activate',
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.forest, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ],
        ),
      );
}

class _AddStaffDialog extends StatefulWidget {
  const _AddStaffDialog();

  @override
  State<_AddStaffDialog> createState() => _AddStaffDialogState();
}

class _AddStaffDialogState extends State<_AddStaffDialog> {
  final _name  = TextEditingController();
  final _email = TextEditingController();
  final _pass  = TextEditingController();
  UserRole _selectedRole = UserRole.staff;
  bool _loading = false;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Add User Account', style: AppTextStyles.titleLarge.copyWith(color: AppColors.adminText)),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _field('Username', _name),
              const SizedBox(height: 12),
              _field('Email', _email, keyboard: TextInputType.emailAddress),
              const SizedBox(height: 12),
              _field('Password', _pass, obscure: true),
              const SizedBox(height: 12),
              DropdownButtonFormField<UserRole>(
                initialValue: _selectedRole,
                decoration: const InputDecoration(labelText: 'Role'),
                dropdownColor: Colors.white,
                items: const [
                  DropdownMenuItem(value: UserRole.admin, child: Text('Admin')),
                  DropdownMenuItem(value: UserRole.staff, child: Text('Staff')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedRole = val);
                  }
                },
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: _loading ? null : _submit,
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.forest, foregroundColor: Colors.white, minimumSize: const Size(80, 38)),
            child: _loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Create'),
          ),
        ],
      );

  Widget _field(String hint, TextEditingController ctrl, {TextInputType? keyboard, bool obscure = false}) =>
      TextField(
        controller: ctrl,
        keyboardType: keyboard,
        obscureText: obscure,
        decoration: InputDecoration(labelText: hint),
        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText),
      );

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      await AuthService.createStaffAccount(
        name: _name.text,
        email: _email.text,
        password: _pass.text,
        role: _selectedRole,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error));
      }
    }
    setState(() => _loading = false);
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          children: [
            const SizedBox(height: 48),
            Icon(Icons.group_outlined, size: 64, color: AppColors.adminTextFaint.withOpacity(0.5)),
            const SizedBox(height: 16),
            Text('No staff accounts yet', style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminTextMuted)),
            const SizedBox(height: 8),
            Text('Click "Add Staff" to create the first inspector account.', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextFaint), textAlign: TextAlign.center),
          ],
        ),
      );
}

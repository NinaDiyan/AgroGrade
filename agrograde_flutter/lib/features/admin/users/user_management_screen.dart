import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/localization/translations.dart';
import '../../../core/services/auth_service.dart';
import '../../../shared/models/user_model.dart';
import '../../../core/providers/user_providers.dart';

class UserManagementScreen extends ConsumerWidget {
  const UserManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final usersAsync = ref.watch(allUsersProvider);
    final t = ref.watch(translationsProvider);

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
                        t.userPermissions,
                        style: AppTextStyles.headlineMedium.copyWith(
                          color: isDark ? Colors.white : AppColors.adminText,
                        ),
                      ),
                      Text(
                        t.pick('Manage all user accounts', 'Urus semua akaun pengguna'),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark ? Colors.white70 : AppColors.adminTextMuted,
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
                        backgroundColor: isDark ? AppColors.mint : AppColors.forest,
                        foregroundColor: isDark ? AppColors.forestDark : Colors.white,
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
                      label: Text(t.pick('Add User', 'Tambah Pengguna')),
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
                Center(child: Text('${t.pick('Error loading accounts', 'Ralat memuatkan akaun')}: $err', style: TextStyle(color: isDark ? Colors.white70 : null))),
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
  IconData? prefixIcon,
  bool isDark = false,
}) {
  return InputDecoration(
    labelText: label,
    hintText: placeholder,
    labelStyle: TextStyle(
      color: isDark ? Colors.white70 : AppColors.adminTextMuted,
      fontSize: 13,
    ),
    hintStyle: TextStyle(
      color: isDark ? Colors.white38 : AppColors.adminTextFaint,
      fontSize: 14,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    floatingLabelBehavior: FloatingLabelBehavior.always,
    filled: true,
    fillColor: isDark ? const Color(0xFF17291F) : const Color(0xFFF9FAFB),
    prefixIcon: prefixIcon != null
        ? Icon(
            prefixIcon,
            color: isDark ? AppColors.mint : AppColors.forest.withOpacity(0.8),
            size: 20,
          )
        : null,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: isDark ? AppColors.mint.withOpacity(0.2) : AppColors.adminBorder,
      ),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: isDark ? AppColors.mint.withOpacity(0.2) : AppColors.adminBorder,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: isDark ? AppColors.mint : AppColors.forest,
        width: 2,
      ),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.error),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.error, width: 2),
    ),
  );
}

// ── User Gallery Card ────────────────────────────────────────────────────────

class _UserGalleryCard extends ConsumerWidget {
  final UserModel user;
  const _UserGalleryCard({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);
    final isAdmin = user.role == UserRole.admin;
    final roleColor = isAdmin
        ? (isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8))
        : (isDark ? AppColors.mint : AppColors.forest);
    final roleBgColor = isAdmin
        ? (isDark ? const Color(0xFF1E3A8A) : const Color(0xFFDBEAFE))
        : (isDark ? const Color(0xFF143823) : AppColors.mintLight);
    final statusColor = user.isActive
        ? (isDark ? AppColors.mint : const Color(0xFF065F46))
        : (isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B));
    final statusBgColor = user.isActive
        ? (isDark ? const Color(0xFF143823) : AppColors.successLight)
        : (isDark ? const Color(0xFF451A1A) : const Color(0xFFFEE2E2));

    return Container(
      decoration: AppDecorations.glossyCard(
        borderRadius: BorderRadius.circular(16),
        isDark: isDark,
        elevated: true,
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
                  backgroundColor: isDark ? const Color(0xFF1B382A) : roleColor,
                  child: Text(
                    user.initials,
                    style: AppTextStyles.headlineMedium.copyWith(
                      color: isDark ? AppColors.mint : Colors.white,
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
                    color: isDark ? Colors.white : AppColors.adminText,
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
                    color: isDark ? Colors.white70 : AppColors.adminTextMuted,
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
                        t.translateRole(user.role.name).toUpperCase(),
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
                            user.isActive ? t.pick('Active', 'Aktif') : t.pick('Inactive', 'Tidak Aktif'),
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
          Container(
            height: 1,
            color: isDark ? AppColors.mint.withOpacity(0.12) : AppColors.adminBorder,
          ),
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
                    label: Text(t.edit, style: const TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: isDark ? Colors.white70 : AppColors.adminTextMuted,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  height: 24,
                  color: isDark ? AppColors.mint.withOpacity(0.12) : AppColors.adminBorder,
                ),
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
                              content: Text('${t.pick('Error', 'Ralat')}: $e'),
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
                      user.isActive ? t.pick('Deactivate', 'Nyahaktif') : t.pick('Activate', 'Aktifkan'),
                      style: const TextStyle(fontSize: 12),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: user.isActive
                          ? const Color(0xFFEF4444)
                          : (isDark ? AppColors.mint : const Color(0xFF065F46)),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  height: 24,
                  color: isDark ? AppColors.mint.withOpacity(0.12) : AppColors.adminBorder,
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () {
                      debugPrint(
                        '[UserManagementScreen/UserCard] Action: "Delete" clicked for user: ${user.name} (${user.uid})',
                      );
                      _confirmDelete(context, ref, isDark);
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 15),
                    label: Text(t.delete, style: const TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFEF4444),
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

  void _confirmDelete(BuildContext context, WidgetRef ref, bool isDark) {
    final t = ref.read(translationsProvider);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF14241B) : Colors.white,
        title: Text(
          t.pick('Delete User?', 'Padam Pengguna?'),
          style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.pick(
                'Are you sure you want to delete "${user.name}"? This action cannot be undone.',
                'Adakah anda pasti mahu memadam "${user.name}"? Tindakan ini tidak boleh dibatalkan.',
              ),
              style: TextStyle(fontSize: 14, color: isDark ? Colors.white70 : AppColors.adminText),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF3B1A1A) : const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFCA5A5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFFCA5A5),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        t.pick('Firebase Auth Requirement', 'Keperluan Firebase Auth'),
                        style: TextStyle(
                          color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t.pick(
                      'Deleting a user only removes their Firestore database profile. '
                      'To completely delete the account and reuse their email (${user.email}), you MUST also manually delete this user from your Firebase Console under the "Authentication" tab.',
                      'Memadam pengguna hanya membuang profil pangkalan data Firestore mereka. '
                      'Untuk memadam akaun sepenuhnya dan menggunakan semula emel (${user.email}), anda MESTI turut memadam pengguna ini secara manual di Firebase Console bawah tab "Authentication".',
                    ),
                    style: TextStyle(
                      color: isDark ? Colors.white70 : const Color(0xFF7F1D1D),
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
            child: Text(
              t.cancel,
              style: TextStyle(color: isDark ? Colors.white70 : AppColors.adminTextMuted),
            ),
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
                      content: Text('${t.pick('Error', 'Ralat')}: $e'),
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
            child: Text(t.delete),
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);
    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF14241B) : Colors.white,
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
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.mint : AppColors.forest,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.manage_accounts_rounded,
                    color: isDark ? AppColors.forestDark : Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        t.pick('Edit User Account', 'Sunting Akaun Pengguna'),
                        style: TextStyle(
                          color: isDark ? Colors.white : AppColors.adminText,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        t.pick('Update user role and status details', 'Kemaskini peranan dan butiran status pengguna'),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark ? Colors.white70 : AppColors.adminTextMuted,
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
                color: isDark ? const Color(0xFF1F382B) : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.close_rounded,
                color: isDark ? Colors.white70 : AppColors.adminText,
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
                TextFormField(
                  controller: _nameCtrl,
                  decoration: _buildDialogFieldDecoration(
                    label: t.pick('Username *', 'Nama Pengguna *'),
                    placeholder: t.pick('Enter username', 'Masukkan nama pengguna'),
                    prefixIcon: Icons.person_rounded,
                    isDark: isDark,
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? Colors.white : AppColors.adminText,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return t.pick('Please enter username', 'Sila masukkan nama pengguna');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                TextFormField(
                  initialValue: widget.user.email,
                  enabled: false,
                  decoration: _buildDialogFieldDecoration(
                    label: t.pick('Email Address', 'Alamat Emel'),
                    placeholder: '',
                    prefixIcon: Icons.email,
                    isDark: isDark,
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? Colors.white60 : AppColors.adminTextMuted,
                  ),
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<UserRole>(
                  value: _selectedRole,
                  decoration: _buildDialogFieldDecoration(
                    label: t.pick('System Role *', 'Peranan Sistem *'),
                    placeholder: t.pick('Select role', 'Pilih peranan'),
                    prefixIcon: Icons.security,
                    isDark: isDark,
                  ),
                  dropdownColor: isDark ? const Color(0xFF14241B) : Colors.white,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? Colors.white : AppColors.adminText,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: UserRole.admin,
                      child: Text(t.translateRole('admin'), style: TextStyle(color: isDark ? Colors.white : AppColors.adminText)),
                    ),
                    DropdownMenuItem(
                      value: UserRole.staff,
                      child: Text(t.translateRole('staff'), style: TextStyle(color: isDark ? Colors.white : AppColors.adminText)),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedRole = val);
                  },
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF192C21) : const Color(0xFFF9FAFB),
                    border: Border.all(
                      color: isDark ? AppColors.mint.withOpacity(0.2) : AppColors.adminBorder,
                    ),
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
                              t.pick('Active Status', 'Status Aktif'),
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: isDark ? Colors.white : AppColors.adminText,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              t.pick('Deactivated users cannot log into the system.', 'Pengguna yang dinyahaktifkan tidak boleh log masuk ke sistem.'),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _isActive,
                        activeColor: isDark ? AppColors.mint : AppColors.forest,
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
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark ? AppColors.mint : AppColors.forest,
                    side: BorderSide(
                      color: isDark ? AppColors.mint.withOpacity(0.4) : AppColors.forest,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(
                    t.cancel,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? AppColors.mint : AppColors.forest,
                    foregroundColor: isDark ? AppColors.forestDark : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    elevation: 0,
                  ),
                  child: _loading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: isDark ? AppColors.forestDark : Colors.white,
                          ),
                        )
                      : Text(
                          t.save,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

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
      if (mounted) {
        final t = ref.read(translationsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${t.pick('Error', 'Ralat')}: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
    if (mounted) setState(() => _loading = false);
  }
}

// ── Add Staff Dialog ─────────────────────────────────────────────────────────

class _AddStaffDialog extends ConsumerStatefulWidget {
  const _AddStaffDialog();

  @override
  ConsumerState<_AddStaffDialog> createState() => _AddStaffDialogState();
}

class _AddStaffDialogState extends ConsumerState<_AddStaffDialog> {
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);
    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF14241B) : Colors.white,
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
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.mint : AppColors.forest,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.group_add,
                    color: isDark ? AppColors.forestDark : Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        t.pick('Add User Account', 'Tambah Akaun Pengguna'),
                        style: TextStyle(
                          color: isDark ? Colors.white : AppColors.adminText,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        t.pick('Create a new system user profile', 'Cipta profil pengguna sistem baharu'),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark ? Colors.white70 : AppColors.adminTextMuted,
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
                color: isDark ? const Color(0xFF1F382B) : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.close_rounded,
                color: isDark ? Colors.white70 : AppColors.adminText,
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
                TextFormField(
                  controller: _name,
                  decoration: _buildDialogFieldDecoration(
                    label: t.pick('Username *', 'Nama Pengguna *'),
                    placeholder: t.pick('Enter username', 'Masukkan nama pengguna'),
                    prefixIcon: Icons.person_rounded,
                    isDark: isDark,
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? Colors.white : AppColors.adminText,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return t.pick('Please enter username', 'Sila masukkan nama pengguna');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _email,
                  decoration: _buildDialogFieldDecoration(
                    label: t.pick('Email Address *', 'Alamat Emel *'),
                    placeholder: t.pick('Enter email address', 'Masukkan alamat emel'),
                    prefixIcon: Icons.email,
                    isDark: isDark,
                  ),
                  keyboardType: TextInputType.emailAddress,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? Colors.white : AppColors.adminText,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return t.pick('Please enter email', 'Sila masukkan emel');
                    }
                    final regex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
                    if (!regex.hasMatch(val.trim())) {
                      return t.pick('Please enter a valid email', 'Sila masukkan emel yang sah');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _pass,
                  obscureText: true,
                  decoration: _buildDialogFieldDecoration(
                    label: t.pick('Password *', 'Kata Laluan *'),
                    placeholder: t.pick('Minimum 6 characters', 'Minimum 6 aksara'),
                    prefixIcon: Icons.lock_rounded,
                    isDark: isDark,
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? Colors.white : AppColors.adminText,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return t.pick('Please enter password', 'Sila masukkan kata laluan');
                    }
                    if (val.trim().length < 6) {
                      return t.pick('Password must be at least 6 characters', 'Kata laluan mesti sekurang-kurangnya 6 aksara');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<UserRole>(
                  value: _selectedRole,
                  decoration: _buildDialogFieldDecoration(
                    label: t.pick('System Role *', 'Peranan Sistem *'),
                    placeholder: t.pick('Select role', 'Pilih peranan'),
                    prefixIcon: Icons.security,
                    isDark: isDark,
                  ),
                  dropdownColor: isDark ? const Color(0xFF14241B) : Colors.white,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? Colors.white : AppColors.adminText,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: UserRole.admin,
                      child: Text(t.translateRole('admin'), style: TextStyle(color: isDark ? Colors.white : AppColors.adminText)),
                    ),
                    DropdownMenuItem(
                      value: UserRole.staff,
                      child: Text(t.translateRole('staff'), style: TextStyle(color: isDark ? Colors.white : AppColors.adminText)),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedRole = val);
                  },
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF192C21) : const Color(0xFFF9FAFB),
                    border: Border.all(
                      color: isDark ? AppColors.mint.withOpacity(0.2) : AppColors.adminBorder,
                    ),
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
                              t.pick('Active Status', 'Status Aktif'),
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: isDark ? Colors.white : AppColors.adminText,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              t.pick('New accounts are active by default.', 'Akaun baharu aktif secara lalai.'),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _isActive,
                        activeColor: isDark ? AppColors.mint : AppColors.forest,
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
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark ? AppColors.mint : AppColors.forest,
                    side: BorderSide(
                      color: isDark ? AppColors.mint.withOpacity(0.4) : AppColors.forest,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(
                    t.cancel,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? AppColors.mint : AppColors.forest,
                    foregroundColor: isDark ? AppColors.forestDark : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    elevation: 0,
                  ),
                  child: _loading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: isDark ? AppColors.forestDark : Colors.white,
                          ),
                        )
                      : Text(
                          t.pick('Create', 'Cipta'),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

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
        final t = ref.read(translationsProvider);
        String errorMessage = '${t.pick('Error', 'Ralat')}: $e';
        if (e.toString().contains('email-already-in-use')) {
          errorMessage = t.pick(
            'This email is already in use by another account in Firebase Authentication. '
            'If you previously deleted this user, you must also manually delete their record from the Firebase Console (Authentication tab) before you can recreate it.',
            'Emel ini sudah digunakan oleh akaun lain dalam Firebase Authentication. '
            'Jika anda pernah memadam pengguna ini, anda mesti memadam rekodnya secara manual di Firebase Console (tab Authentication) sebelum menciptanya semula.',
          );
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

class _EmptyState extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 48),
          Icon(
            Icons.group_outlined,
            size: 64,
            color: isDark ? Colors.white38 : AppColors.adminTextFaint.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            t.pick('No user accounts yet', 'Tiada akaun pengguna lagi'),
            style: AppTextStyles.titleMedium.copyWith(
              color: isDark ? Colors.white70 : AppColors.adminTextMuted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t.pick('Click "Add User" to create the first account.', 'Tekan "Tambah Pengguna" untuk mencipta akaun pertama.'),
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark ? Colors.white38 : AppColors.adminTextFaint,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

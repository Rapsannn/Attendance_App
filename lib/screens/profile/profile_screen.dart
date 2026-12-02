import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/date_helper.dart';
import '../../utils/dummy_data.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/profile_header.dart';
import '../../widgets/confirmation_dialog.dart';

/// Halaman Profil Pengguna (Membaca profil dari Firestore, edit nama & nomor telepon, dan logout)
class ProfileScreen extends StatefulWidget {
  final UserModel? user;

  const ProfileScreen({super.key, this.user});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();
  final DummyData _dummy = DummyData();

  UserModel get _currentUser => widget.user ?? _dummy.currentUser;

  void _showEditProfileSheet() {
    final user = _currentUser;
    final nameCtrl = TextEditingController(text: user.displayName);
    final phoneCtrl = TextEditingController(text: user.phone ?? '');
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Ubah Profil',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: isSaving ? null : () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: nameCtrl,
                      label: 'Nama Lengkap',
                      hint: 'Masukkan nama lengkap',
                      validator: (v) => Validators.required(v, 'Nama tidak boleh kosong'),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: phoneCtrl,
                      label: 'Nomor Telepon',
                      hint: '081234567890',
                      keyboardType: TextInputType.phone,
                      validator: Validators.phone,
                    ),
                    const SizedBox(height: 24),
                    CustomButton(
                      text: 'Simpan Perubahan',
                      isLoading: isSaving,
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;

                        setModalState(() => isSaving = true);
                        final newName = nameCtrl.text.trim();
                        final newPhone = phoneCtrl.text.trim().isNotEmpty
                            ? phoneCtrl.text.trim()
                            : null;

                        try {
                          await _firestoreService.updateUserProfile(
                            uid: user.uid,
                            displayName: newName,
                            phone: newPhone,
                          );
                          await _authService.updateDisplayName(newName);

                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();

                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Profil berhasil diperbarui'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        } catch (e) {
                          setModalState(() => isSaving = false);
                          if (!mounted) return;
                          final msg = e.toString().replaceFirst('Exception: ', '');
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(msg),
                              backgroundColor: Colors.red.shade600,
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _handleLogout() async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Konfirmasi Keluar',
      message: 'Apakah Anda yakin ingin keluar dari akun ini?',
      confirmText: 'Keluar',
      isDestructive: true,
    );

    if (confirmed == true) {
      try {
        await _authService.signOut();
        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal keluar dari akun: $e'),
              backgroundColor: Colors.red.shade600,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Profil Saya'),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Profil Reusable
            ProfileHeader(
              user: user,
              onEditPressed: _showEditProfileSheet,
            ),
            const SizedBox(height: 24),

            // Card Informasi Akun
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Informasi Akun',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildInfoTile(
                    icon: Icons.person_outline,
                    title: 'Nama Lengkap',
                    value: user.displayName,
                  ),
                  const Divider(height: 24),
                  _buildInfoTile(
                    icon: Icons.email_outlined,
                    title: 'Email (Tidak dapat diubah)',
                    value: user.email,
                  ),
                  const Divider(height: 24),
                  _buildInfoTile(
                    icon: Icons.phone_outlined,
                    title: 'Nomor Telepon',
                    value: user.phone ?? 'Belum diisi',
                  ),
                  const Divider(height: 24),
                  _buildInfoTile(
                    icon: Icons.shield_outlined,
                    title: 'Role Hak Akses',
                    value: user.isAdmin ? 'Admin' : 'Participant (Peserta)',
                  ),
                  if (user.createdAt != null) ...[
                    const Divider(height: 24),
                    _buildInfoTile(
                      icon: Icons.calendar_today_outlined,
                      title: 'Terdaftar Sejak',
                      value: DateHelper.formatFullDate(user.createdAt!),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Tombol Logout
            CustomButton(
              text: 'Keluar dari Akun',
              icon: Icons.logout_rounded,
              type: CustomButtonType.danger,
              onPressed: _handleLogout,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey.shade600),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

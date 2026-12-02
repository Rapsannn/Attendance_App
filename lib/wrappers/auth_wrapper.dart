import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/dummy_data.dart';
import '../widgets/custom_button.dart';
import '../widgets/state_indicators.dart';
import '../screens/auth/login_screen.dart';
import '../screens/home/admin_home_screen.dart';
import '../screens/home/participant_home_screen.dart';

/// Wrapper untuk memantau persistensi sesi Firebase Authentication
/// serta mengarahkan pengguna ke Dashboard sesuai role dari Cloud Firestore.
class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authService.authStateChanges,
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: AppLoadingIndicator(message: 'Memeriksa sesi login...'),
          );
        }

        if (authSnapshot.hasError) {
          return Scaffold(
            body: AppErrorState(
              message: 'Gagal memeriksa sesi autentikasi.',
              onRetry: () => setState(() {}),
            ),
          );
        }

        final firebaseUser = authSnapshot.data;
        if (firebaseUser == null) {
          return const LoginScreen();
        }

        // Jika sudah login, baca profil dan role pengguna dari Firestore secara real-time
        return StreamBuilder<UserModel?>(
          stream: _firestoreService.streamUserProfile(firebaseUser.uid),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: AppLoadingIndicator(message: 'Memuat profil pengguna...'),
              );
            }

            if (profileSnapshot.hasError) {
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppErrorState(
                          message:
                              'Gagal memuat profil dari database. Pastikan koneksi internet aktif dan Firestore Rules sudah sesuai.',
                          onRetry: () => setState(() {}),
                        ),
                        const SizedBox(height: 12),
                        CustomButton(
                          text: 'Keluar Akun',
                          type: CustomButtonType.danger,
                          width: 160,
                          height: 42,
                          onPressed: () => _authService.signOut(),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            final userModel = profileSnapshot.data;
            if (userModel == null) {
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppLoadingIndicator(
                          message:
                              'Menyiapkan profil pengguna... Jika halaman ini tidak berpindah, profil akun Anda belum tersedia di Firestore.',
                        ),
                        const SizedBox(height: 16),
                        CustomButton(
                          text: 'Kembali ke Login',
                          type: CustomButtonType.outlined,
                          width: 180,
                          height: 42,
                          onPressed: () => _authService.signOut(),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            // Sinkronisasi ke DummyData agar fitur sesi/riwayat Fase 2 tetap selaras hingga Fase 4
            DummyData().setCurrentUser(userModel);

            if (userModel.isAdmin) {
              return AdminHomeScreen(user: userModel);
            }
            return ParticipantHomeScreen(user: userModel);
          },
        );
      },
    );
  }
}

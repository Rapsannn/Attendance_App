import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import 'firestore_service.dart';

/// Service untuk menangani autentikasi pengguna menggunakan Firebase Authentication
/// serta pembuatan dokumen profil di Cloud Firestore.
class AuthService {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  final FirestoreService _firestoreService = FirestoreService();

  /// Stream status login pengguna untuk persistensi sesi otomatis
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Pengguna Firebase yang sedang login saat ini
  User? get currentUser => _auth.currentUser;

  /// Mendaftarkan akun baru menggunakan email dan password, lalu menyimpan profil ke Firestore.
  /// Role pengguna otomatis ditetapkan sebagai `participant`.
  Future<UserModel> registerWithEmailAndPassword({
    required String displayName,
    required String email,
    required String password,
    String? phone,
  }) async {
    User? createdUser;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      createdUser = credential.user;

      if (createdUser == null) {
        throw Exception('Gagal membuat akun pengguna.');
      }

      // Perbarui displayName pada profil Firebase Auth
      await createdUser.updateDisplayName(displayName.trim());

      // Buat dokumen profil di Firestore (role default: participant)
      await _firestoreService.createUserProfile(
        uid: createdUser.uid,
        displayName: displayName.trim(),
        email: email.trim(),
        phone: phone != null && phone.trim().isNotEmpty ? phone.trim() : null,
      );

      final profile = await _firestoreService.getUserProfile(createdUser.uid);
      if (profile == null) {
        throw Exception('Profil berhasil dibuat, namun gagal dimuat ulang.');
      }
      return profile;
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e));
    } catch (e) {
      // Jika gagal membuat dokumen Firestore setelah akun Auth dibuat,
      // hapus akun Auth agar tidak terjadi data yatim (orphan account).
      if (createdUser != null) {
        try {
          await createdUser.delete();
        } catch (_) {}
      }
      rethrow;
    }
  }

  /// Login pengguna menggunakan email dan password, lalu membaca profil & role dari Firestore.
  Future<UserModel> loginWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;

      if (user == null) {
        throw Exception('Gagal masuk ke akun.');
      }

      final profile = await _firestoreService.getUserProfile(user.uid);
      if (profile == null) {
        await _auth.signOut();
        throw Exception(
          'Data profil pengguna tidak ditemukan di Firestore. Hubungi administrator.',
        );
      }

      return profile;
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  /// Memperbarui displayName di FirebaseAuth dan Firestore
  Future<void> updateDisplayName(String displayName) async {
    final user = _auth.currentUser;
    if (user != null) {
      await user.updateDisplayName(displayName.trim());
    }
  }

  /// Keluar dari akun aktif (hapus sesi autentikasi)
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Menerjemahkan kode error FirebaseAuth ke pesan bahasa Indonesia yang mudah dipahami
  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan. Hubungi administrator.';
      case 'user-not-found':
        return 'Akun dengan email tersebut tidak ditemukan.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan gunakan email lain atau masuk.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah. Gunakan minimal 6 karakter.';
      case 'operation-not-allowed':
        return 'Metode login email/password belum diaktifkan di Firebase Console.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan gagal. Coba beberapa saat lagi.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringan Anda.';
      default:
        return 'Autentikasi gagal: ${e.message ?? e.code}';
    }
  }
}

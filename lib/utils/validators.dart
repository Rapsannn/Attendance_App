/// Kumpulan fungsi validasi form input
class Validators {
  /// Validasi input tidak boleh kosong
  static String? required(String? value, [String message = 'Field ini wajib diisi']) {
    if (value == null || value.trim().isEmpty) {
      return message;
    }
    return null;
  }

  /// Validasi format email
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email wajib diisi';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Format email tidak valid';
    }
    return null;
  }

  /// Validasi password minimal 6 karakter
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password wajib diisi';
    }
    if (value.length < 6) {
      return 'Password minimal 6 karakter';
    }
    return null;
  }

  /// Validasi konfirmasi password harus cocok
  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Konfirmasi password wajib diisi';
    }
    if (value != password) {
      return 'Konfirmasi password tidak cocok';
    }
    return null;
  }

  /// Validasi nomor telepon
  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // opsional
    }
    final phoneRegex = RegExp(r'^[0-9+]{9,15}$');
    if (!phoneRegex.hasMatch(value.trim())) {
      return 'Nomor telepon tidak valid';
    }
    return null;
  }
}

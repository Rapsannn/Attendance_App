import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

enum CameraPermissionResult {
  granted,
  denied,
  permanentlyDenied,
}

/// Service untuk mengelola izin perangkat (seperti izin kamera) menggunakan permission_handler
class PermissionService {
  /// Memeriksa dan meminta izin akses kamera
  Future<CameraPermissionResult> requestCameraPermission() async {
    if (kIsWeb) {
      return CameraPermissionResult.granted;
    }

    var status = await Permission.camera.status;
    if (status.isGranted || status.isLimited) {
      return CameraPermissionResult.granted;
    }

    status = await Permission.camera.request();
    if (status.isGranted || status.isLimited) {
      return CameraPermissionResult.granted;
    }

    if (status.isPermanentlyDenied) {
      return CameraPermissionResult.permanentlyDenied;
    }

    return CameraPermissionResult.denied;
  }

  /// Membuka pengaturan aplikasi agar pengguna dapat mengaktifkan izin secara manual
  Future<bool> openSettings() {
    return openAppSettings();
  }
}

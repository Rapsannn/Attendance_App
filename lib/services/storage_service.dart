import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

/// Service untuk kompresi dan penyimpanan foto presensi dalam format Base64.
/// Menggunakan Cloud Firestore sebagai penyimpanan utama sesuai ketentuan versi 1.0 pada PRD.
class StorageService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// Mengompres foto agar ukuran ringan (ideal untuk disimpan sebagai Base64 di Firestore)
  Future<Uint8List> compressImage(Uint8List rawBytes) async {
    try {
      final compressed = await FlutterImageCompress.compressWithList(
        rawBytes,
        minWidth: 640,
        minHeight: 640,
        quality: 60,
        format: CompressFormat.jpeg,
      );
      if (compressed.isNotEmpty) {
        return Uint8List.fromList(compressed);
      }
      return rawBytes;
    } catch (_) {
      // Fallback jika platform tidak mendukung kompresi native
      return rawBytes;
    }
  }

  /// Mengompres dan mengunggah foto presensi (Base64) ke collection `attendance_photos`.
  /// Mengembalikan path referensi dokumen foto (contoh: `attendance_photos/{sessionId}_{uid}_checkin`).
  Future<String> uploadAttendancePhoto({
    required String sessionId,
    required String participantUid,
    required String type, // 'checkin' atau 'checkout'
    required Uint8List imageBytes,
  }) async {
    try {
      final compressedBytes = await compressImage(imageBytes);

      // Batasi ukuran maksimum agar aman di bawah limit dokumen Firestore (1 MB)
      if (compressedBytes.lengthInBytes > 700 * 1024) {
        throw Exception(
          'Ukuran foto terlalu besar setelah kompresi. Silakan ambil foto ulang.',
        );
      }

      final base64String = base64Encode(compressedBytes);
      final docId = '${sessionId}_${participantUid}_$type';
      final storagePath = 'attendance_photos/$docId';

      await _firestore.collection('attendance_photos').doc(docId).set({
        'sessionId': sessionId,
        'participantUid': participantUid,
        'type': type,
        'mimeType': 'image/jpeg',
        'base64Data': base64String,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return storagePath;
    } on FirebaseException catch (e) {
      throw Exception('Gagal mengunggah foto presensi: ${e.message ?? e.code}');
    }
  }

  /// Mengambil bytes foto dari Firestore berdasarkan `photoPath` yang tersimpan di `attendance_records`
  Future<Uint8List?> getPhotoBytes(String photoPath) async {
    if (photoPath.isEmpty || !photoPath.contains('/')) {
      return null;
    }

    try {
      final doc = await _firestore.doc(photoPath).get();
      if (!doc.exists || doc.data() == null) {
        return null;
      }

      final base64Data = doc.data()!['base64Data'] as String?;
      if (base64Data == null || base64Data.isEmpty) {
        return null;
      }

      return base64Decode(base64Data);
    } on FirebaseException catch (e) {
      throw Exception('Gagal memuat foto presensi: ${e.message ?? e.code}');
    } catch (_) {
      return null;
    }
  }
}

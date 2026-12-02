import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/attendance_session_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../services/permission_service.dart';
import '../../services/storage_service.dart';
import '../../utils/date_helper.dart';
import '../../utils/dummy_data.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/custom_button.dart';

enum AttendanceType { checkIn, checkOut }

/// Halaman Check-in / Check-out menggunakan Kamera Perangkat, Kompresi Foto,
/// Upload Base64 ke Firestore, dan Pencatatan Presensi.
class AttendanceScreen extends StatefulWidget {
  final AttendanceSessionModel session;
  final AttendanceType type;

  const AttendanceScreen({
    super.key,
    required this.session,
    required this.type,
  });

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final PermissionService _permissionService = PermissionService();
  final StorageService _storageService = StorageService();
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();
  final ImagePicker _imagePicker = ImagePicker();

  Uint8List? _capturedBytes;
  bool _isOpeningCamera = false;
  bool _isSubmitting = false;

  bool get _isCheckIn => widget.type == AttendanceType.checkIn;

  Future<void> _captureFromCamera() async {
    if (_isOpeningCamera || _isSubmitting) return;

    setState(() => _isOpeningCamera = true);
    try {
      final permResult = await _permissionService.requestCameraPermission();

      if (!mounted) return;
      if (permResult == CameraPermissionResult.permanentlyDenied) {
        final openSettings = await ConfirmationDialog.show(
          context,
          title: 'Izin Kamera Diperlukan',
          message:
              'Izin kamera ditolak secara permanen. Buka pengaturan aplikasi untuk mengaktifkan akses kamera.',
          confirmText: 'Buka Pengaturan',
        );
        if (openSettings == true) {
          await _permissionService.openSettings();
        }
        return;
      }

      if (permResult == CameraPermissionResult.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Izin kamera diperlukan untuk mengambil foto presensi.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      final XFile? picked = await _imagePicker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 85,
      );

      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _capturedBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka kamera: $e'),
          backgroundColor: Colors.red.shade600,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isOpeningCamera = false);
      }
    }
  }

  void _retakePhoto() {
    setState(() {
      _capturedBytes = null;
    });
  }

  Future<void> _submitAttendance() async {
    if (_capturedBytes == null || _isSubmitting) return;

    final firebaseUser = _authService.currentUser;
    if (firebaseUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesi login tidak valid. Silakan masuk kembali.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // Ambil nama terbaru dari Firestore atau fallback ke DummyData/Auth
      final profile = await _firestoreService.getUserProfile(firebaseUser.uid);
      final participantName = profile?.displayName.isNotEmpty == true
          ? profile!.displayName
          : (firebaseUser.displayName ?? DummyData().currentUser.displayName);

      // Kompres & unggah foto
      final storagePath = await _storageService.uploadAttendancePhoto(
        sessionId: widget.session.id,
        participantUid: firebaseUser.uid,
        type: _isCheckIn ? 'checkin' : 'checkout',
        imageBytes: _capturedBytes!,
      );

      // Simpan data presensi ke Firestore (dengan validasi & anti-ganda)
      if (_isCheckIn) {
        await _firestoreService.performCheckIn(
          session: widget.session,
          uid: firebaseUser.uid,
          participantName: participantName,
          photoPath: storagePath,
        );
      } else {
        await _firestoreService.performCheckOut(
          session: widget.session,
          uid: firebaseUser.uid,
          photoPath: storagePath,
        );
      }

      if (!mounted) return;
      final actionLabel = _isCheckIn ? 'Check-in' : 'Check-out';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$actionLabel berhasil disimpan!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: Colors.red.shade600,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final actionLabel = _isCheckIn ? 'Check-in' : 'Check-out';
    final now = DateTime.now();

    final isLate = _isCheckIn
        ? now.isAfter(widget.session.checkInOnTimeUntil)
        : now.isAfter(widget.session.checkOutDueAt);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          actionLabel,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Header Info Sesi & Waktu
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    _isCheckIn ? Icons.login_rounded : Icons.logout_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.session.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Sekarang: ${DateHelper.formatTime(now)} • Perkiraan Status: ${isLate ? "Terlambat" : "Tepat Waktu"}',
                          style: TextStyle(
                            color: isLate ? Colors.amberAccent : Colors.greenAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Area Kamera / Preview Foto
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: double.infinity,
                    color: const Color(0xFF1E293B),
                    child: _capturedBytes == null
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.camera_alt_outlined,
                                  size: 56,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(height: 20),
                              const Text(
                                'Ambil Foto Bukti Kehadiran',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 32),
                                child: Text(
                                  'Tekan tombol kamera di bawah untuk membuka kamera perangkat dan mengambil foto $actionLabel.',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.75),
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          )
                        : Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.memory(
                                _capturedBytes!,
                                fit: BoxFit.cover,
                              ),
                              Positioned(
                                bottom: 12,
                                left: 12,
                                right: 12,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    'Preview Foto $actionLabel • Siap dikirim',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),

            // Kontrol Bawah: Tombol Ambil Foto / Konfirmasi
            Container(
              padding: const EdgeInsets.all(24),
              color: Colors.black,
              child: _capturedBytes == null
                  ? CustomButton(
                      text: 'Buka Kamera',
                      icon: Icons.camera_alt_rounded,
                      isLoading: _isOpeningCamera,
                      onPressed: _captureFromCamera,
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: CustomButton(
                            text: 'Foto Ulang',
                            type: CustomButtonType.outlined,
                            onPressed: _isSubmitting ? null : _retakePhoto,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: CustomButton(
                            text: 'Konfirmasi & Kirim',
                            isLoading: _isSubmitting,
                            onPressed: _submitAttendance,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

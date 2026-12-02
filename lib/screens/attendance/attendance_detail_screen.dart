import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../models/attendance_record_model.dart';
import '../../models/attendance_session_model.dart';
import '../../services/firestore_service.dart';
import '../../services/storage_service.dart';
import '../../utils/date_helper.dart';
import '../../widgets/attendance_status_badge.dart';

/// Halaman Detail Riwayat Presensi Peserta (Menampilkan foto asli dari Firestore)
class AttendanceDetailScreen extends StatefulWidget {
  final AttendanceRecordModel record;
  final AttendanceSessionModel? session;

  const AttendanceDetailScreen({
    super.key,
    required this.record,
    this.session,
  });

  @override
  State<AttendanceDetailScreen> createState() => _AttendanceDetailScreenState();
}

class _AttendanceDetailScreenState extends State<AttendanceDetailScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final StorageService _storageService = StorageService();
  late Future<AttendanceSessionModel?> _sessionFuture;

  @override
  void initState() {
    super.initState();
    _sessionFuture = widget.session != null
        ? Future.value(widget.session)
        : _firestoreService.getSessionById(widget.record.sessionId);
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Detail Presensi'),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: FutureBuilder<AttendanceSessionModel?>(
        future: _sessionFuture,
        builder: (context, snapshot) {
          final currentSession = snapshot.data ?? widget.session;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Card Info Peserta & Sesi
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
                      Text(
                        currentSession?.title ?? 'Sesi Presensi',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (currentSession != null) ...[
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 16,
                              color: Colors.grey.shade600,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                currentSession.location,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      const Divider(height: 1),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Nama Peserta:',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          Text(
                            record.participantName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Card Check-in Info
                _buildActionCard(
                  context,
                  title: 'Presensi Check-in',
                  icon: Icons.login_rounded,
                  color: Colors.green,
                  time: record.checkInAt != null
                      ? DateHelper.formatDateTime(record.checkInAt!)
                      : 'Belum Check-in',
                  status: record.checkInStatus,
                  photoPath: record.checkInPhotoPath,
                ),
                const SizedBox(height: 16),

                // Card Check-out Info
                _buildActionCard(
                  context,
                  title: 'Presensi Check-out',
                  icon: Icons.logout_rounded,
                  color: Colors.indigo,
                  time: record.checkOutAt != null
                      ? DateHelper.formatDateTime(record.checkOutAt!)
                      : 'Belum Checkout',
                  status: record.checkOutStatus,
                  photoPath: record.checkOutPhotoPath,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildActionCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required MaterialColor color,
    required String time,
    required String status,
    String? photoPath,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color.shade700, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
              AttendanceStatusBadge(status: status),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Waktu Pencatatan:',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
          const SizedBox(height: 2),
          Text(
            time,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 16),

          // Foto Lampiran Presensi
          Text(
            'Lampiran Foto:',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
          const SizedBox(height: 8),
          if (photoPath != null && photoPath.isNotEmpty)
            _AttendancePhotoViewer(
              photoPath: photoPath,
              storageService: _storageService,
            )
          else
            Container(
              padding: const EdgeInsets.all(16),
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Center(
                child: Text(
                  'Tidak ada foto dilampirkan',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Widget pemuat dan penampil foto presensi dari Firestore (Base64 -> Image.memory)
class _AttendancePhotoViewer extends StatefulWidget {
  final String photoPath;
  final StorageService storageService;

  const _AttendancePhotoViewer({
    required this.photoPath,
    required this.storageService,
  });

  @override
  State<_AttendancePhotoViewer> createState() => _AttendancePhotoViewerState();
}

class _AttendancePhotoViewerState extends State<_AttendancePhotoViewer> {
  late Future<Uint8List?> _photoFuture;

  @override
  void initState() {
    super.initState();
    _photoFuture = widget.storageService.getPhotoBytes(widget.photoPath);
  }

  void _showFullScreenPhoto(Uint8List bytes) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _photoFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: 180,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }

        if (snapshot.hasError) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.broken_image_outlined, color: Colors.red.shade400),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Gagal memuat foto: ${snapshot.error.toString().replaceFirst("Exception: ", "")}',
                    style: TextStyle(fontSize: 12, color: Colors.red.shade700),
                  ),
                ),
              ],
            ),
          );
        }

        final bytes = snapshot.data;
        if (bytes == null) {
          return Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                'Foto tidak tersedia',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
              ),
            ),
          );
        }

        return GestureDetector(
          onTap: () => _showFullScreenPhoto(bytes),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                Image.memory(
                  bytes,
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
                Container(
                  margin: const EdgeInsets.all(8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.zoom_in, color: Colors.white, size: 14),
                      SizedBox(width: 4),
                      Text(
                        'Perbesar',
                        style: TextStyle(color: Colors.white, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

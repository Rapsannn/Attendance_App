import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/attendance_record_model.dart';
import '../../models/attendance_session_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/date_helper.dart';
import '../../utils/dummy_data.dart';
import '../../widgets/attendance_status_badge.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/state_indicators.dart';
import '../attendance/attendance_detail_screen.dart';
import '../attendance/attendance_screen.dart';
import 'session_form_screen.dart';
import 'session_monitor_screen.dart';

/// Halaman Detail Informasi Sesi Presensi (Terintegrasi Cloud Firestore)
class SessionDetailScreen extends StatefulWidget {
  final String sessionId;
  final bool? isAdmin;

  const SessionDetailScreen({
    super.key,
    required this.sessionId,
    this.isAdmin,
  });

  @override
  State<SessionDetailScreen> createState() => _SessionDetailScreenState();
}

class _SessionDetailScreenState extends State<SessionDetailScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();
  Timer? _scheduleRefreshTimer;

  @override
  void initState() {
    super.initState();
    // Perbarui UI berkala agar tombol Check-in / Check-out otomatis aktif saat waktunya tiba
    _scheduleRefreshTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) {
        if (mounted) setState(() {});
      },
    );
  }

  @override
  void dispose() {
    _scheduleRefreshTimer?.cancel();
    super.dispose();
  }

  bool get _isAdmin => widget.isAdmin ?? DummyData().currentUser.isAdmin;
  String get _currentUid =>
      _authService.currentUser?.uid ?? DummyData().currentUser.uid;

  Future<void> _handleDelete(AttendanceSessionModel session) async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Hapus Sesi',
      message:
          'Apakah Anda yakin ingin menghapus sesi "${session.title}"? Tindakan ini tidak dapat dibatalkan.',
      confirmText: 'Hapus',
      isDestructive: true,
    );

    if (confirmed == true && mounted) {
      try {
        await _firestoreService.deleteSession(session.id);
        if (!mounted) return;
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sesi berhasil dihapus'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    }
  }

  Future<void> _updateStatus(String sessionId, String newStatus) async {
    try {
      await _firestoreService.updateSessionStatus(sessionId, newStatus);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status sesi diperbarui menjadi $newStatus'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red.shade600,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AttendanceSessionModel?>(
      stream: _firestoreService.streamSessionById(widget.sessionId),
      builder: (context, sessionSnapshot) {
        if (sessionSnapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Sesi')),
            body: const AppLoadingIndicator(message: 'Memuat detail sesi...'),
          );
        }

        if (sessionSnapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Sesi')),
            body: AppErrorState(
              message: 'Gagal memuat detail sesi.',
              onRetry: () => setState(() {}),
            ),
          );
        }

        final session = sessionSnapshot.data;
        if (session == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Sesi')),
            body: const AppEmptyState(
              title: 'Sesi Tidak Ditemukan',
              description: 'Sesi presensi ini mungkin telah dihapus oleh admin.',
              icon: Icons.event_busy_outlined,
            ),
          );
        }

        if (_isAdmin) {
          return _buildScaffold(context, session, null);
        }

        // Untuk Participant, pantau juga status presensi pribadinya pada sesi ini
        return StreamBuilder<AttendanceRecordModel?>(
          stream: _firestoreService.streamUserRecordForSession(
            session.id,
            _currentUid,
          ),
          builder: (context, recordSnapshot) {
            return _buildScaffold(context, session, recordSnapshot.data);
          },
        );
      },
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    AttendanceSessionModel session,
    AttendanceRecordModel? myRecord,
  ) {
    final theme = Theme.of(context);
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Detail Sesi'),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        actions: [
          if (_isAdmin)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Color(0xFF1E293B)),
              onSelected: (value) {
                if (value == 'edit') {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) =>
                          SessionFormScreen(sessionToEdit: session),
                    ),
                  );
                } else if (value == 'delete') {
                  _handleDelete(session);
                } else if (value == 'publish') {
                  _updateStatus(session.id, 'published');
                } else if (value == 'complete') {
                  _updateStatus(session.id, 'completed');
                } else if (value == 'cancel') {
                  _updateStatus(session.id, 'cancelled');
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 20),
                      SizedBox(width: 10),
                      Text('Edit Sesi'),
                    ],
                  ),
                ),
                if (session.isDraft)
                  const PopupMenuItem(
                    value: 'publish',
                    child: Row(
                      children: [
                        Icon(Icons.public, size: 20, color: Colors.blue),
                        SizedBox(width: 10),
                        Text('Publikasikan'),
                      ],
                    ),
                  ),
                if (!session.isCompleted)
                  const PopupMenuItem(
                    value: 'complete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 20,
                          color: Colors.green,
                        ),
                        SizedBox(width: 10),
                        Text('Tandai Selesai'),
                      ],
                    ),
                  ),
                if (!session.isCancelled)
                  const PopupMenuItem(
                    value: 'cancel',
                    child: Row(
                      children: [
                        Icon(
                          Icons.cancel_outlined,
                          size: 20,
                          color: Colors.orange,
                        ),
                        SizedBox(width: 10),
                        Text('Batalkan Sesi'),
                      ],
                    ),
                  ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 20, color: Colors.red),
                      SizedBox(width: 10),
                      Text('Hapus Sesi'),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              offset: const Offset(0, -4),
              blurRadius: 10,
            ),
          ],
        ),
        child: SafeArea(
          child: _isAdmin
              ? CustomButton(
                  text: 'Monitor Presensi Peserta',
                  icon: Icons.people_alt_outlined,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => SessionMonitorScreen(
                          sessionId: session.id,
                          session: session,
                        ),
                      ),
                    );
                  },
                )
              : _buildParticipantActionButton(session, myRecord, now),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status & Judul
            Row(
              children: [
                AttendanceStatusBadge(
                  status: session.status,
                  isSessionStatus: true,
                ),
                const SizedBox(width: 8),
                AttendanceStatusBadge(
                  status: session.timingStatusLabel,
                  isTimingStatus: true,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              session.title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 12),

            // Card Deskripsi & Lokasi
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.location_on,
                        color: theme.colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          session.location,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Text(
                    'Deskripsi Kegiatan:',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    session.description,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade800,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Peringatan & Status Presensi Saya (Khusus Participant)
            if (!_isAdmin) ...[
              _buildCheckoutWarningIfAny(session, myRecord, now),
              _buildMyAttendanceStatusCard(session, myRecord),
              const SizedBox(height: 16),
            ],

            // Card Jadwal Pelaksanaan
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Jadwal Acara & Waktu Presensi',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildScheduleRow(
                    'Waktu Acara',
                    '${DateHelper.formatShortDate(session.startAt)}, ${DateHelper.formatTimeRange(session.startAt, session.endAt)}',
                    Icons.event_outlined,
                  ),
                  const Divider(height: 20),
                  _buildScheduleRow(
                    'Check-in Dibuka',
                    DateHelper.formatTime(session.checkInOpensAt),
                    Icons.login_rounded,
                  ),
                  _buildScheduleRow(
                    'Batas Tepat Waktu',
                    DateHelper.formatTime(session.checkInOnTimeUntil),
                    Icons.timer_outlined,
                    hint: 'Lewat jam ini ditandai Terlambat',
                  ),
                  _buildScheduleRow(
                    'Check-in Ditutup',
                    DateHelper.formatTime(session.checkInClosesAt),
                    Icons.lock_clock_outlined,
                  ),
                  const Divider(height: 20),
                  _buildScheduleRow(
                    'Check-out Dibuka',
                    DateHelper.formatTime(session.checkOutOpensAt),
                    Icons.logout_rounded,
                  ),
                  _buildScheduleRow(
                    'Batas Tepat Waktu Checkout',
                    DateHelper.formatTime(session.checkOutDueAt),
                    Icons.timer_outlined,
                  ),
                  _buildScheduleRow(
                    'Check-out Ditutup',
                    DateHelper.formatTime(session.checkOutClosesAt),
                    Icons.lock_clock_outlined,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckoutWarningIfAny(
    AttendanceSessionModel session,
    AttendanceRecordModel? record,
    DateTime now,
  ) {
    if (record == null || !record.hasCheckedIn || record.hasCheckedOut) {
      return const SizedBox.shrink();
    }

    if (now.isAfter(session.checkOutClosesAt)) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red.shade700),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Status: Belum Checkout. Batas akhir waktu check-out telah terlewati dan hal ini tercatat di monitoring admin.',
                style: TextStyle(fontSize: 12, color: Colors.red.shade900),
              ),
            ),
          ],
        ),
      );
    }

    if (now.isAfter(session.checkOutDueAt)) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.orange.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.orange.shade200),
        ),
        child: Row(
          children: [
            Icon(Icons.access_alarm, color: Colors.orange.shade800),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Peringatan: Anda melewati target waktu check-out. Segera lakukan check-out sebelum ditutup pukul ${DateHelper.formatTime(session.checkOutClosesAt)}.',
                style: TextStyle(fontSize: 12, color: Colors.orange.shade900),
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildScheduleRow(
    String label,
    String value,
    IconData icon, {
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.grey.shade600),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
                if (hint != null)
                  Text(
                    hint,
                    style: TextStyle(fontSize: 11, color: Colors.orange.shade700),
                  ),
              ],
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyAttendanceStatusCard(
    AttendanceSessionModel session,
    AttendanceRecordModel? record,
  ) {
    if (record == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.blue.shade100),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Anda belum melakukan presensi untuk sesi ini.',
                style: TextStyle(fontSize: 13, color: Color(0xFF1E3A8A)),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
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
              const Text(
                'Status Kehadiran Anda',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => AttendanceDetailScreen(
                        record: record,
                        session: session,
                      ),
                    ),
                  );
                },
                child: Text(
                  'Lihat Detail',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Check-in',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 4),
                    AttendanceStatusBadge(status: record.checkInStatus),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Check-out',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 4),
                    AttendanceStatusBadge(status: record.checkOutStatus),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildParticipantActionButton(
    AttendanceSessionModel session,
    AttendanceRecordModel? record,
    DateTime now,
  ) {
    if (session.isCancelled) {
      return const CustomButton(
        text: 'Sesi Ini Telah Dibatalkan',
        onPressed: null,
      );
    }

    if (session.isCompleted && record == null) {
      return const CustomButton(
        text: 'Sesi Telah Selesai',
        onPressed: null,
      );
    }

    // Belum check-in
    if (record == null) {
      if (now.isBefore(session.checkInOpensAt)) {
        return const CustomButton(
          text: 'Check-in Belum Dibuka',
          onPressed: null,
        );
      }
      if (now.isAfter(session.checkInClosesAt)) {
        return const CustomButton(
          text: 'Check-in Sudah Ditutup',
          onPressed: null,
        );
      }
      return CustomButton(
        text: 'Check-in Sekarang',
        icon: Icons.camera_alt_outlined,
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => AttendanceScreen(
                session: session,
                type: AttendanceType.checkIn,
              ),
            ),
          );
        },
      );
    }

    // Sudah check-in tapi belum checkout
    if (!record.hasCheckedOut) {
      if (session.isCompleted) {
        return const CustomButton(
          text: 'Sesi Telah Selesai (Belum Checkout)',
          onPressed: null,
        );
      }
      if (now.isBefore(session.checkOutOpensAt)) {
        return const CustomButton(
          text: 'Sudah Check-in (Check-out Belum Dibuka)',
          onPressed: null,
        );
      }
      if (now.isAfter(session.checkOutClosesAt)) {
        return const CustomButton(
          text: 'Batas Waktu Check-out Terlewati',
          onPressed: null,
        );
      }
      return CustomButton(
        text: 'Check-out Sekarang',
        icon: Icons.logout_rounded,
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => AttendanceScreen(
                session: session,
                type: AttendanceType.checkOut,
              ),
            ),
          );
        },
      );
    }

    // Sudah check-in dan checkout
    return CustomButton(
      text: 'Presensi Selesai • Lihat Detail',
      type: CustomButtonType.secondary,
      icon: Icons.check_circle_outline,
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => AttendanceDetailScreen(
              record: record,
              session: session,
            ),
          ),
        );
      },
    );
  }
}

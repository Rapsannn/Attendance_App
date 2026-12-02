import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../models/attendance_session_model.dart';
import '../models/attendance_record_model.dart';

/// Service penyedia dan pengelola state dummy data untuk evaluasi UI Fase 2
class DummyData extends ChangeNotifier {
  // Singleton pattern agar state dummy konsisten selama sesi aplikasi berjalan
  static final DummyData _instance = DummyData._internal();
  factory DummyData() => _instance;
  DummyData._internal() {
    _initDummyData();
  }

  // --- Dummy Users ---
  late UserModel adminUser;
  late UserModel participantUser;
  late UserModel currentUser;

  // --- Dummy Sessions ---
  late List<AttendanceSessionModel> sessions;

  // --- Dummy Records ---
  late List<AttendanceRecordModel> records;

  void _initDummyData() {
    final now = DateTime.now();

    adminUser = UserModel(
      uid: 'admin_001',
      displayName: 'Budi Santoso (Admin)',
      email: 'admin@smartattendance.id',
      phone: '081234567890',
      role: 'admin',
      createdAt: now.subtract(const Duration(days: 30)),
      updatedAt: now.subtract(const Duration(days: 5)),
    );

    participantUser = UserModel(
      uid: 'user_001',
      displayName: 'Ahmad Fauzi',
      email: 'ahmad.fauzi@student.id',
      phone: '089876543210',
      role: 'participant',
      createdAt: now.subtract(const Duration(days: 20)),
      updatedAt: now.subtract(const Duration(days: 2)),
    );

    // Default current user saat aplikasi dibuka pertama kali
    currentUser = participantUser;

    // Sesi 1: Sedang buka Check-in (Check-in Dibuka sekarang)
    final session1 = AttendanceSessionModel(
      id: 'session_001',
      title: 'Workshop Flutter & Firebase 2026',
      description: 'Pelatihan pembuatan aplikasi mobile modern dengan Flutter dan backend Firebase Cloud Firestore.',
      location: 'Lab Komputer 3, Gedung Utama',
      startAt: now.subtract(const Duration(minutes: 15)),
      endAt: now.add(const Duration(hours: 3)),
      checkInOpensAt: now.subtract(const Duration(minutes: 30)),
      checkInOnTimeUntil: now.add(const Duration(minutes: 15)),
      checkInClosesAt: now.add(const Duration(hours: 1)),
      checkOutOpensAt: now.add(const Duration(hours: 2, minutes: 30)),
      checkOutDueAt: now.add(const Duration(hours: 3)),
      checkOutClosesAt: now.add(const Duration(hours: 3, minutes: 30)),
      status: 'published',
      createdBy: adminUser.uid,
      createdAt: now.subtract(const Duration(days: 2)),
    );

    // Sesi 2: Sedang buka Check-out (Check-out Dibuka sekarang)
    final session2 = AttendanceSessionModel(
      id: 'session_002',
      title: 'Kuliah Umum: AI Software Engineering',
      description: 'Seminar inspiratif pemanfaatan AI-assisted development dan Vibe Coding dalam industri perangkat lunak.',
      location: 'Auditorium Lantai 4',
      startAt: now.subtract(const Duration(hours: 2)),
      endAt: now.add(const Duration(minutes: 30)),
      checkInOpensAt: now.subtract(const Duration(hours: 2, minutes: 30)),
      checkInOnTimeUntil: now.subtract(const Duration(hours: 1, minutes: 45)),
      checkInClosesAt: now.subtract(const Duration(hours: 1)),
      checkOutOpensAt: now.subtract(const Duration(minutes: 15)),
      checkOutDueAt: now.add(const Duration(minutes: 30)),
      checkOutClosesAt: now.add(const Duration(hours: 1)),
      status: 'published',
      createdBy: adminUser.uid,
      createdAt: now.subtract(const Duration(days: 4)),
    );

    // Sesi 3: Akan Datang (Upcoming - Belum Dibuka)
    final session3 = AttendanceSessionModel(
      id: 'session_003',
      title: 'Praktikum Pemrograman Mobile: Pertemuan 8',
      description: 'Praktikum integrasi REST API dan arsitektur State Management pada Flutter.',
      location: 'Lab Rekayasa Perangkat Lunak',
      startAt: now.add(const Duration(days: 1, hours: 8)),
      endAt: now.add(const Duration(days: 1, hours: 11)),
      checkInOpensAt: now.add(const Duration(days: 1, hours: 7, minutes: 30)),
      checkInOnTimeUntil: now.add(const Duration(days: 1, hours: 8)),
      checkInClosesAt: now.add(const Duration(days: 1, hours: 8, minutes: 45)),
      checkOutOpensAt: now.add(const Duration(days: 1, hours: 10, minutes: 45)),
      checkOutDueAt: now.add(const Duration(days: 1, hours: 11)),
      checkOutClosesAt: now.add(const Duration(days: 1, hours: 11, minutes: 30)),
      status: 'published',
      createdBy: adminUser.uid,
      createdAt: now.subtract(const Duration(days: 1)),
    );

    // Sesi 4: Sudah Selesai (Completed)
    final session4 = AttendanceSessionModel(
      id: 'session_004',
      title: 'Bootcamp Flutter Intermediate: Sesi 1',
      description: 'Pendalaman navigasi, model data, dan widget lifecycle di Flutter.',
      location: 'Ruang Seminar 201',
      startAt: now.subtract(const Duration(days: 3, hours: 4)),
      endAt: now.subtract(const Duration(days: 3, hours: 1)),
      checkInOpensAt: now.subtract(const Duration(days: 3, hours: 4, minutes: 30)),
      checkInOnTimeUntil: now.subtract(const Duration(days: 3, hours: 4)),
      checkInClosesAt: now.subtract(const Duration(days: 3, hours: 3)),
      checkOutOpensAt: now.subtract(const Duration(days: 3, hours: 1, minutes: 30)),
      checkOutDueAt: now.subtract(const Duration(days: 3, hours: 1)),
      checkOutClosesAt: now.subtract(const Duration(days: 3, minutes: 30)),
      status: 'completed',
      createdBy: adminUser.uid,
      createdAt: now.subtract(const Duration(days: 7)),
    );

    // Sesi 5: Draft (Hanya terlihat oleh Admin)
    final session5 = AttendanceSessionModel(
      id: 'session_005',
      title: 'Evaluasi Tengah Semester Praktikum (Draft)',
      description: 'Sesi ujian komprehensif implementasi proyek Flutter.',
      location: 'Lab Terpadu Gedung C',
      startAt: now.add(const Duration(days: 5, hours: 9)),
      endAt: now.add(const Duration(days: 5, hours: 12)),
      checkInOpensAt: now.add(const Duration(days: 5, hours: 8, minutes: 30)),
      checkInOnTimeUntil: now.add(const Duration(days: 5, hours: 9)),
      checkInClosesAt: now.add(const Duration(days: 5, hours: 9, minutes: 30)),
      checkOutOpensAt: now.add(const Duration(days: 5, hours: 11, minutes: 45)),
      checkOutDueAt: now.add(const Duration(days: 5, hours: 12)),
      checkOutClosesAt: now.add(const Duration(days: 5, hours: 12, minutes: 30)),
      status: 'draft',
      createdBy: adminUser.uid,
      createdAt: now.subtract(const Duration(hours: 5)),
    );

    // Sesi 6: Dibatalkan (Cancelled)
    final session6 = AttendanceSessionModel(
      id: 'session_006',
      title: 'Diskusi Teknis Cloud Architecture (Dibatalkan)',
      description: 'Sesi ditunda karena pemeliharaan sistem server utama.',
      location: 'Daring via Google Meet',
      startAt: now.subtract(const Duration(days: 1)),
      endAt: now.subtract(const Duration(days: 1, hours: -2)),
      checkInOpensAt: now.subtract(const Duration(days: 1, minutes: 30)),
      checkInOnTimeUntil: now.subtract(const Duration(days: 1)),
      checkInClosesAt: now.subtract(const Duration(days: 1, hours: -1)),
      checkOutOpensAt: now.subtract(const Duration(days: 1, hours: -1, minutes: 45)),
      checkOutDueAt: now.subtract(const Duration(days: 1, hours: -2)),
      checkOutClosesAt: now.subtract(const Duration(days: 1, hours: -2, minutes: 30)),
      status: 'cancelled',
      createdBy: adminUser.uid,
      createdAt: now.subtract(const Duration(days: 3)),
    );

    sessions = [session1, session2, session3, session4, session5, session6];

    // Dummy Attendance Records
    records = [
      // Sesi 2: Ahmad Fauzi sudah check-in on-time, belum checkout
      AttendanceRecordModel(
        id: 'rec_001',
        sessionId: 'session_002',
        participantUid: participantUser.uid,
        participantName: participantUser.displayName,
        checkInAt: now.subtract(const Duration(hours: 2, minutes: 10)),
        checkInStatus: 'on_time',
        checkInPhotoPath: 'mock_checkin_01.jpg',
        checkOutAt: null,
        checkOutStatus: 'not_yet',
        checkOutPhotoPath: null,
        createdAt: now.subtract(const Duration(hours: 2, minutes: 10)),
      ),
      // Sesi 4: Ahmad Fauzi sudah check-in & check-out lengkap (on-time)
      AttendanceRecordModel(
        id: 'rec_002',
        sessionId: 'session_004',
        participantUid: participantUser.uid,
        participantName: participantUser.displayName,
        checkInAt: now.subtract(const Duration(days: 3, hours: 4, minutes: 15)),
        checkInStatus: 'on_time',
        checkInPhotoPath: 'mock_checkin_02.jpg',
        checkOutAt: now.subtract(const Duration(days: 3, hours: 1, minutes: 5)),
        checkOutStatus: 'on_time',
        checkOutPhotoPath: 'mock_checkout_02.jpg',
        createdAt: now.subtract(const Duration(days: 3, hours: 4, minutes: 15)),
      ),
      // Peserta lain di Sesi 2 (untuk demo Monitoring Admin)
      AttendanceRecordModel(
        id: 'rec_003',
        sessionId: 'session_002',
        participantUid: 'user_002',
        participantName: 'Siti Rahmawati',
        checkInAt: now.subtract(const Duration(hours: 1, minutes: 30)),
        checkInStatus: 'late',
        checkInPhotoPath: 'mock_checkin_03.jpg',
        checkOutAt: null,
        checkOutStatus: 'not_yet',
        checkOutPhotoPath: null,
        createdAt: now.subtract(const Duration(hours: 1, minutes: 30)),
      ),
      AttendanceRecordModel(
        id: 'rec_004',
        sessionId: 'session_002',
        participantUid: 'user_003',
        participantName: 'Dimas Wicaksono',
        checkInAt: now.subtract(const Duration(hours: 2, minutes: 20)),
        checkInStatus: 'on_time',
        checkInPhotoPath: 'mock_checkin_04.jpg',
        checkOutAt: now.subtract(const Duration(minutes: 5)),
        checkOutStatus: 'on_time',
        checkOutPhotoPath: 'mock_checkout_04.jpg',
        createdAt: now.subtract(const Duration(hours: 2, minutes: 20)),
      ),
      AttendanceRecordModel(
        id: 'rec_005',
        sessionId: 'session_001',
        participantUid: 'user_002',
        participantName: 'Siti Rahmawati',
        checkInAt: now.subtract(const Duration(minutes: 20)),
        checkInStatus: 'on_time',
        checkInPhotoPath: 'mock_checkin_05.jpg',
        checkOutAt: null,
        checkOutStatus: 'not_yet',
        checkOutPhotoPath: null,
        createdAt: now.subtract(const Duration(minutes: 20)),
      ),
    ];
  }

  // --- Role Switcher & Auth Simulation ---
  void setCurrentUser(UserModel user, {bool notify = false}) {
    currentUser = user;
    if (notify) notifyListeners();
  }

  void switchRole(String role) {
    if (role == 'admin') {
      currentUser = adminUser;
    } else {
      currentUser = participantUser;
    }
    notifyListeners();
  }

  void loginAsAdmin() {
    currentUser = adminUser;
    notifyListeners();
  }

  void loginAsParticipant() {
    currentUser = participantUser;
    notifyListeners();
  }

  void updateProfile({required String displayName, String? phone}) {
    currentUser = currentUser.copyWith(
      displayName: displayName,
      phone: phone,
      updatedAt: DateTime.now(),
    );
    if (currentUser.isAdmin) {
      adminUser = currentUser;
    } else {
      participantUser = currentUser;
    }
    notifyListeners();
  }

  // --- Session Management Simulation ---
  List<AttendanceSessionModel> getPublishedSessions() {
    return sessions.where((s) => s.isPublished || s.isCompleted).toList();
  }

  AttendanceSessionModel? getSessionById(String id) {
    try {
      return sessions.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  void addSession(AttendanceSessionModel session) {
    sessions.insert(0, session);
    notifyListeners();
  }

  void updateSession(AttendanceSessionModel updated) {
    final index = sessions.indexWhere((s) => s.id == updated.id);
    if (index != -1) {
      sessions[index] = updated;
      notifyListeners();
    }
  }

  void deleteSession(String id) {
    sessions.removeWhere((s) => s.id == id);
    notifyListeners();
  }

  // --- Attendance Record Simulation ---
  AttendanceRecordModel? getRecordForSessionAndUser(String sessionId, String uid) {
    try {
      return records.firstWhere(
        (r) => r.sessionId == sessionId && r.participantUid == uid,
      );
    } catch (_) {
      return null;
    }
  }

  List<AttendanceRecordModel> getRecordsForSession(String sessionId) {
    return records.where((r) => r.sessionId == sessionId).toList();
  }

  List<AttendanceRecordModel> getRecordsForUser(String uid) {
    return records.where((r) => r.participantUid == uid).toList();
  }

  void submitCheckIn({
    required String sessionId,
    required String photoPath,
  }) {
    final now = DateTime.now();
    final session = getSessionById(sessionId);
    String status = 'on_time';
    if (session != null && now.isAfter(session.checkInOnTimeUntil)) {
      status = 'late';
    }

    final newRecord = AttendanceRecordModel(
      id: 'rec_${DateTime.now().millisecondsSinceEpoch}',
      sessionId: sessionId,
      participantUid: currentUser.uid,
      participantName: currentUser.displayName,
      checkInAt: now,
      checkInStatus: status,
      checkInPhotoPath: photoPath,
      checkOutAt: null,
      checkOutStatus: 'not_yet',
      checkOutPhotoPath: null,
      createdAt: now,
      updatedAt: now,
    );

    // Hapus jika sudah ada record sebelumnya untuk user & sesi ini
    records.removeWhere(
      (r) => r.sessionId == sessionId && r.participantUid == currentUser.uid,
    );
    records.insert(0, newRecord);
    notifyListeners();
  }

  void submitCheckOut({
    required String sessionId,
    required String photoPath,
  }) {
    final now = DateTime.now();
    final session = getSessionById(sessionId);
    String outStatus = 'on_time';
    if (session != null && now.isAfter(session.checkOutDueAt)) {
      outStatus = 'late';
    }

    final index = records.indexWhere(
      (r) => r.sessionId == sessionId && r.participantUid == currentUser.uid,
    );

    if (index != -1) {
      final existing = records[index];
      records[index] = existing.copyWith(
        checkOutAt: now,
        checkOutStatus: outStatus,
        checkOutPhotoPath: photoPath,
        updatedAt: now,
      );
    } else {
      // Jika belum ada check-in record
      final newRecord = AttendanceRecordModel(
        id: 'rec_${DateTime.now().millisecondsSinceEpoch}',
        sessionId: sessionId,
        participantUid: currentUser.uid,
        participantName: currentUser.displayName,
        checkInAt: now.subtract(const Duration(hours: 1)),
        checkInStatus: 'on_time',
        checkInPhotoPath: photoPath,
        checkOutAt: now,
        checkOutStatus: outStatus,
        checkOutPhotoPath: photoPath,
        createdAt: now,
        updatedAt: now,
      );
      records.insert(0, newRecord);
    }
    notifyListeners();
  }
}

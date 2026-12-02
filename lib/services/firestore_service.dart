import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/attendance_record_model.dart';
import '../models/attendance_session_model.dart';
import '../models/user_model.dart';

/// Service untuk mengelola komunikasi data dengan Cloud Firestore:
/// - `users`: profil & role pengguna
/// - `attendance_sessions`: daftar sesi presensi
/// - `attendance_records`: catatan kehadiran peserta
class FirestoreService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');

  CollectionReference<Map<String, dynamic>> get _sessionsCollection =>
      _firestore.collection('attendance_sessions');

  CollectionReference<Map<String, dynamic>> get _recordsCollection =>
      _firestore.collection('attendance_records');

  // ===========================================================================
  // 1. USER PROFILE (`users/{uid}`)
  // ===========================================================================

  /// Membuat dokumen profil pengguna baru di Firestore (`users/{uid}`).
  /// Role ditetapkan secara paksa sebagai `participant` demi keamanan.
  Future<void> createUserProfile({
    required String uid,
    required String displayName,
    required String email,
    String? phone,
  }) async {
    try {
      await _usersCollection.doc(uid).set({
        'uid': uid,
        'displayName': displayName,
        'email': email,
        'phone': phone,
        'role': 'participant',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw Exception(_mapFirestoreError(e));
    } catch (e) {
      throw Exception('Gagal menyimpan profil pengguna ke database.');
    }
  }

  /// Mengambil data profil pengguna satu kali berdasarkan UID.
  Future<UserModel?> getUserProfile(String uid) async {
    try {
      final doc = await _usersCollection.doc(uid).get();
      if (!doc.exists || doc.data() == null) {
        return null;
      }
      return UserModel.fromFirestore(doc);
    } on FirebaseException catch (e) {
      throw Exception(_mapFirestoreError(e));
    } catch (e) {
      throw Exception('Gagal mengambil data profil pengguna.');
    }
  }

  /// Memantau perubahan data profil pengguna secara real-time berdasarkan UID.
  Stream<UserModel?> streamUserProfile(String uid) {
    return _usersCollection.doc(uid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) {
        return null;
      }
      return UserModel.fromFirestore(doc);
    });
  }

  /// Memperbarui data profil yang diizinkan (nama lengkap & nomor telepon).
  Future<void> updateUserProfile({
    required String uid,
    required String displayName,
    String? phone,
  }) async {
    try {
      await _usersCollection.doc(uid).update({
        'displayName': displayName,
        'phone': phone,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw Exception(_mapFirestoreError(e));
    } catch (e) {
      throw Exception('Gagal memperbarui profil pengguna.');
    }
  }

  // ===========================================================================
  // 2. ATTENDANCE SESSIONS (`attendance_sessions/{sessionId}`)
  // ===========================================================================

  /// Membuat sesi presensi baru oleh Admin
  Future<String> createSession(AttendanceSessionModel session) async {
    final scheduleError = session.validateSchedule();
    if (scheduleError != null) {
      throw Exception(scheduleError);
    }

    try {
      final docRef = await _sessionsCollection.add(session.toMap(isNew: true));
      return docRef.id;
    } on FirebaseException catch (e) {
      throw Exception(_mapFirestoreError(e));
    }
  }

  /// Memperbarui sesi presensi yang sudah ada oleh Admin
  Future<void> updateSession(AttendanceSessionModel session) async {
    final scheduleError = session.validateSchedule();
    if (scheduleError != null) {
      throw Exception(scheduleError);
    }

    try {
      await _sessionsCollection
          .doc(session.id)
          .update(session.toMap(isNew: false));
    } on FirebaseException catch (e) {
      throw Exception(_mapFirestoreError(e));
    }
  }

  /// Mengubah status sesi (`draft`, `published`, `cancelled`, `completed`)
  Future<void> updateSessionStatus(String sessionId, String status) async {
    try {
      await _sessionsCollection.doc(sessionId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw Exception(_mapFirestoreError(e));
    }
  }

  /// Menghapus sesi presensi oleh Admin
  Future<void> deleteSession(String sessionId) async {
    try {
      await _sessionsCollection.doc(sessionId).delete();
    } on FirebaseException catch (e) {
      throw Exception(_mapFirestoreError(e));
    }
  }

  /// Stream semua sesi (khusus Admin) diurutkan terbaru
  Stream<List<AttendanceSessionModel>> streamAllSessions() {
    return _sessionsCollection.snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => AttendanceSessionModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) => b.startAt.compareTo(a.startAt));
      return list;
    });
  }

  /// Stream sesi yang dapat dilihat oleh Participant (tidak termasuk draft)
  Stream<List<AttendanceSessionModel>> streamPublishedSessions() {
    return _sessionsCollection
        .where('status', whereIn: ['published', 'completed', 'cancelled'])
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => AttendanceSessionModel.fromFirestore(doc))
              .toList();
          list.sort((a, b) => b.startAt.compareTo(a.startAt));
          return list;
        });
  }

  /// Stream detail satu sesi secara real-time
  Stream<AttendanceSessionModel?> streamSessionById(String sessionId) {
    return _sessionsCollection.doc(sessionId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return AttendanceSessionModel.fromFirestore(doc);
    });
  }

  /// Mengambil detail satu sesi sekali
  Future<AttendanceSessionModel?> getSessionById(String sessionId) async {
    try {
      final doc = await _sessionsCollection.doc(sessionId).get();
      if (!doc.exists || doc.data() == null) return null;
      return AttendanceSessionModel.fromFirestore(doc);
    } on FirebaseException catch (e) {
      throw Exception(_mapFirestoreError(e));
    }
  }

  // ===========================================================================
  // 3. ATTENDANCE RECORDS (`attendance_records/{sessionId_uid}`)
  // ===========================================================================

  /// Stream status presensi peserta tertentu pada sesi tertentu
  Stream<AttendanceRecordModel?> streamUserRecordForSession(
    String sessionId,
    String uid,
  ) {
    final docId = AttendanceRecordModel.buildDocId(sessionId, uid);
    return _recordsCollection.doc(docId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return AttendanceRecordModel.fromFirestore(doc);
    });
  }

  /// Stream seluruh riwayat presensi pribadi peserta
  Stream<List<AttendanceRecordModel>> streamRecordsForUser(String uid) {
    return _recordsCollection
        .where('participantUid', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => AttendanceRecordModel.fromFirestore(doc))
              .toList();
          list.sort((a, b) {
            final dateA = a.checkInAt ?? a.createdAt ?? DateTime(2000);
            final dateB = b.checkInAt ?? b.createdAt ?? DateTime(2000);
            return dateB.compareTo(dateA);
          });
          return list;
        });
  }

  /// Stream seluruh catatan presensi pada suatu sesi (khusus Admin Monitoring)
  Stream<List<AttendanceRecordModel>> streamRecordsForSession(
    String sessionId,
  ) {
    return _recordsCollection
        .where('sessionId', isEqualTo: sessionId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => AttendanceRecordModel.fromFirestore(doc))
              .toList();
          list.sort((a, b) {
            final dateA = a.checkInAt ?? a.createdAt ?? DateTime(2000);
            final dateB = b.checkInAt ?? b.createdAt ?? DateTime(2000);
            return dateB.compareTo(dateA);
          });
          return list;
        });
  }

  /// Stream seluruh catatan presensi (untuk ringkasan Dashboard Admin)
  Stream<List<AttendanceRecordModel>> streamAllRecords() {
    return _recordsCollection.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => AttendanceRecordModel.fromFirestore(doc))
          .toList();
    });
  }

  /// Mencatat Check-in peserta dengan validasi jadwal, transaksi anti-ganda, dan serverTimestamp
  Future<AttendanceRecordModel> performCheckIn({
    required AttendanceSessionModel session,
    required String uid,
    required String participantName,
    required String photoPath,
  }) async {
    if (!session.isPublished) {
      throw Exception('Sesi tidak aktif untuk melakukan check-in.');
    }

    final now = DateTime.now();
    if (now.isBefore(session.checkInOpensAt)) {
      throw Exception('Waktu check-in belum dibuka.');
    }
    if (now.isAfter(session.checkInClosesAt)) {
      throw Exception('Waktu check-in sudah ditutup.');
    }

    final checkInStatus =
        now.isAfter(session.checkInOnTimeUntil) ? 'late' : 'on_time';
    final docId = AttendanceRecordModel.buildDocId(session.id, uid);
    final docRef = _recordsCollection.doc(docId);

    try {
      await _firestore.runTransaction((transaction) async {
        final existing = await transaction.get(docRef);
        if (existing.exists && existing.data()?['checkInAt'] != null) {
          throw Exception('Anda sudah melakukan check-in pada sesi ini.');
        }

        transaction.set(docRef, {
          'sessionId': session.id,
          'participantUid': uid,
          'participantName': participantName,
          'checkInAt': FieldValue.serverTimestamp(),
          'checkInStatus': checkInStatus,
          'checkInPhotoPath': photoPath,
          'checkOutAt': null,
          'checkOutStatus': 'not_yet',
          'checkOutPhotoPath': null,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      final created = await docRef.get();
      return AttendanceRecordModel.fromFirestore(created);
    } on FirebaseException catch (e) {
      throw Exception(_mapFirestoreError(e));
    }
  }

  /// Mencatat Check-out peserta dengan validasi check-in sebelumnya, jadwal, dan anti-ganda
  Future<AttendanceRecordModel> performCheckOut({
    required AttendanceSessionModel session,
    required String uid,
    required String photoPath,
  }) async {
    if (!session.isPublished) {
      throw Exception('Sesi tidak aktif untuk melakukan check-out.');
    }

    final now = DateTime.now();
    if (now.isBefore(session.checkOutOpensAt)) {
      throw Exception('Waktu check-out belum dibuka.');
    }
    if (now.isAfter(session.checkOutClosesAt)) {
      throw Exception('Batas akhir waktu check-out sudah terlewati.');
    }

    final checkOutStatus =
        now.isAfter(session.checkOutDueAt) ? 'late' : 'on_time';
    final docId = AttendanceRecordModel.buildDocId(session.id, uid);
    final docRef = _recordsCollection.doc(docId);

    try {
      await _firestore.runTransaction((transaction) async {
        final existing = await transaction.get(docRef);
        if (!existing.exists || existing.data()?['checkInAt'] == null) {
          throw Exception(
            'Anda harus melakukan check-in terlebih dahulu sebelum check-out.',
          );
        }
        if (existing.data()?['checkOutAt'] != null) {
          throw Exception('Anda sudah melakukan check-out pada sesi ini.');
        }

        transaction.update(docRef, {
          'checkOutAt': FieldValue.serverTimestamp(),
          'checkOutStatus': checkOutStatus,
          'checkOutPhotoPath': photoPath,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      final updated = await docRef.get();
      return AttendanceRecordModel.fromFirestore(updated);
    } on FirebaseException catch (e) {
      throw Exception(_mapFirestoreError(e));
    }
  }

  String _mapFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Akses ditolak. Periksa Firestore Security Rules Anda.';
      case 'unavailable':
        return 'Layanan database tidak tersedia. Periksa koneksi internet Anda.';
      case 'not-found':
        return 'Data yang diminta tidak ditemukan di database.';
      default:
        return 'Terjadi kesalahan database: ${e.message ?? e.code}';
    }
  }
}

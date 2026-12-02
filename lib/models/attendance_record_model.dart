import 'package:cloud_firestore/cloud_firestore.dart';

/// Model data riwayat kehadiran per peserta per sesi (`attendance_records/{sessionId_uid}`)
class AttendanceRecordModel {
  final String id;
  final String sessionId;
  final String participantUid;
  final String participantName;
  final DateTime? checkInAt;
  final String checkInStatus; // 'on_time', 'late', 'not_yet'
  final String? checkInPhotoPath;
  final DateTime? checkOutAt;
  final String checkOutStatus; // 'on_time', 'late', 'not_yet'
  final String? checkOutPhotoPath;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AttendanceRecordModel({
    required this.id,
    required this.sessionId,
    required this.participantUid,
    required this.participantName,
    this.checkInAt,
    required this.checkInStatus,
    this.checkInPhotoPath,
    this.checkOutAt,
    required this.checkOutStatus,
    this.checkOutPhotoPath,
    this.createdAt,
    this.updatedAt,
  });

  /// Format ID dokumen sesuai PRD: `{sessionId}_{uid}` untuk mencegah presensi ganda
  static String buildDocId(String sessionId, String uid) => '${sessionId}_$uid';

  bool get hasCheckedIn => checkInAt != null;
  bool get hasCheckedOut => checkOutAt != null;
  bool get isCheckInLate => checkInStatus == 'late';
  bool get isCheckInOnTime => checkInStatus == 'on_time';
  bool get isCheckOutLate => checkOutStatus == 'late';
  bool get isCheckOutOnTime => checkOutStatus == 'on_time';

  /// Membuat objek dari Map Firestore
  factory AttendanceRecordModel.fromMap(
    Map<String, dynamic> map,
    String documentId,
  ) {
    return AttendanceRecordModel(
      id: documentId,
      sessionId: map['sessionId'] as String? ?? '',
      participantUid: map['participantUid'] as String? ?? '',
      participantName: map['participantName'] as String? ?? '',
      checkInAt: _parseTimestamp(map['checkInAt']),
      checkInStatus: map['checkInStatus'] as String? ?? 'not_yet',
      checkInPhotoPath: map['checkInPhotoPath'] as String?,
      checkOutAt: _parseTimestamp(map['checkOutAt']),
      checkOutStatus: map['checkOutStatus'] as String? ?? 'not_yet',
      checkOutPhotoPath: map['checkOutPhotoPath'] as String?,
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
    );
  }

  /// Membuat objek dari DocumentSnapshot Firestore
  factory AttendanceRecordModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return AttendanceRecordModel.fromMap(data, doc.id);
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  AttendanceRecordModel copyWith({
    String? id,
    String? sessionId,
    String? participantUid,
    String? participantName,
    DateTime? checkInAt,
    String? checkInStatus,
    String? checkInPhotoPath,
    DateTime? checkOutAt,
    String? checkOutStatus,
    String? checkOutPhotoPath,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AttendanceRecordModel(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      participantUid: participantUid ?? this.participantUid,
      participantName: participantName ?? this.participantName,
      checkInAt: checkInAt ?? this.checkInAt,
      checkInStatus: checkInStatus ?? this.checkInStatus,
      checkInPhotoPath: checkInPhotoPath ?? this.checkInPhotoPath,
      checkOutAt: checkOutAt ?? this.checkOutAt,
      checkOutStatus: checkOutStatus ?? this.checkOutStatus,
      checkOutPhotoPath: checkOutPhotoPath ?? this.checkOutPhotoPath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

/// Model data sesi atau acara presensi
class AttendanceSessionModel {
  final String id;
  final String title;
  final String description;
  final String location;
  final DateTime startAt;
  final DateTime endAt;
  final DateTime checkInOpensAt;
  final DateTime checkInOnTimeUntil;
  final DateTime checkInClosesAt;
  final DateTime checkOutOpensAt;
  final DateTime checkOutDueAt;
  final DateTime checkOutClosesAt;
  final String status; // 'draft', 'published', 'cancelled', 'completed'
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AttendanceSessionModel({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.startAt,
    required this.endAt,
    required this.checkInOpensAt,
    required this.checkInOnTimeUntil,
    required this.checkInClosesAt,
    required this.checkOutOpensAt,
    required this.checkOutDueAt,
    required this.checkOutClosesAt,
    required this.status,
    required this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  bool get isDraft => status == 'draft';
  bool get isPublished => status == 'published';
  bool get isCancelled => status == 'cancelled';
  bool get isCompleted => status == 'completed';

  /// Menghitung status waktu relatif saat ini
  String get timingStatusLabel {
    final now = DateTime.now();
    if (isCancelled) return 'Dibatalkan';
    if (isCompleted) return 'Selesai';
    if (now.isBefore(checkInOpensAt)) return 'Belum Dibuka';
    if (!now.isBefore(checkInOpensAt) && !now.isAfter(checkInClosesAt)) {
      return 'Check-in Dibuka';
    }
    if (!now.isBefore(checkOutOpensAt) && !now.isAfter(checkOutClosesAt)) {
      return 'Check-out Dibuka';
    }
    if (now.isAfter(checkOutClosesAt)) return 'Selesai';
    return 'Berlangsung';
  }

  /// Validasi urutan waktu agar masuk akal sebelum disimpan ke Firestore
  String? validateSchedule() {
    if (!endAt.isAfter(startAt)) {
      return 'Waktu selesai kegiatan harus setelah waktu mulai.';
    }
    if (checkInOnTimeUntil.isBefore(checkInOpensAt)) {
      return 'Batas tepat waktu check-in tidak boleh sebelum check-in dibuka.';
    }
    if (checkInClosesAt.isBefore(checkInOnTimeUntil)) {
      return 'Batas akhir check-in tidak boleh sebelum batas tepat waktu.';
    }
    if (checkOutDueAt.isBefore(checkOutOpensAt)) {
      return 'Batas check-out tidak boleh sebelum check-out dibuka.';
    }
    if (checkOutClosesAt.isBefore(checkOutDueAt)) {
      return 'Batas akhir check-out tidak boleh sebelum batas check-out.';
    }
    if (checkOutOpensAt.isBefore(checkInOpensAt)) {
      return 'Check-out tidak boleh dibuka sebelum check-in dibuka.';
    }
    if (checkOutClosesAt.isBefore(checkInClosesAt)) {
      return 'Check-out tidak boleh ditutup sebelum check-in ditutup.';
    }
    return null;
  }

  /// Membuat objek dari Map Firestore
  factory AttendanceSessionModel.fromMap(
    Map<String, dynamic> map,
    String documentId,
  ) {
    return AttendanceSessionModel(
      id: documentId,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      location: map['location'] as String? ?? '',
      startAt: _parseTimestamp(map['startAt']) ?? DateTime.now(),
      endAt: _parseTimestamp(map['endAt']) ?? DateTime.now(),
      checkInOpensAt: _parseTimestamp(map['checkInOpensAt']) ?? DateTime.now(),
      checkInOnTimeUntil:
          _parseTimestamp(map['checkInOnTimeUntil']) ?? DateTime.now(),
      checkInClosesAt: _parseTimestamp(map['checkInClosesAt']) ?? DateTime.now(),
      checkOutOpensAt: _parseTimestamp(map['checkOutOpensAt']) ?? DateTime.now(),
      checkOutDueAt: _parseTimestamp(map['checkOutDueAt']) ?? DateTime.now(),
      checkOutClosesAt:
          _parseTimestamp(map['checkOutClosesAt']) ?? DateTime.now(),
      status: map['status'] as String? ?? 'draft',
      createdBy: map['createdBy'] as String? ?? '',
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
    );
  }

  /// Membuat objek dari DocumentSnapshot Firestore
  factory AttendanceSessionModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return AttendanceSessionModel.fromMap(data, doc.id);
  }

  /// Mengonversi objek ke Map untuk disimpan ke Firestore
  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'title': title,
      'description': description,
      'location': location,
      'startAt': Timestamp.fromDate(startAt),
      'endAt': Timestamp.fromDate(endAt),
      'checkInOpensAt': Timestamp.fromDate(checkInOpensAt),
      'checkInOnTimeUntil': Timestamp.fromDate(checkInOnTimeUntil),
      'checkInClosesAt': Timestamp.fromDate(checkInClosesAt),
      'checkOutOpensAt': Timestamp.fromDate(checkOutOpensAt),
      'checkOutDueAt': Timestamp.fromDate(checkOutDueAt),
      'checkOutClosesAt': Timestamp.fromDate(checkOutClosesAt),
      'status': status,
      'createdBy': createdBy,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  AttendanceSessionModel copyWith({
    String? id,
    String? title,
    String? description,
    String? location,
    DateTime? startAt,
    DateTime? endAt,
    DateTime? checkInOpensAt,
    DateTime? checkInOnTimeUntil,
    DateTime? checkInClosesAt,
    DateTime? checkOutOpensAt,
    DateTime? checkOutDueAt,
    DateTime? checkOutClosesAt,
    String? status,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AttendanceSessionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      location: location ?? this.location,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      checkInOpensAt: checkInOpensAt ?? this.checkInOpensAt,
      checkInOnTimeUntil: checkInOnTimeUntil ?? this.checkInOnTimeUntil,
      checkInClosesAt: checkInClosesAt ?? this.checkInClosesAt,
      checkOutOpensAt: checkOutOpensAt ?? this.checkOutOpensAt,
      checkOutDueAt: checkOutDueAt ?? this.checkOutDueAt,
      checkOutClosesAt: checkOutClosesAt ?? this.checkOutClosesAt,
      status: status ?? this.status,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:attendance_app/models/attendance_record_model.dart';
import 'package:attendance_app/models/attendance_session_model.dart';
import 'package:attendance_app/models/user_model.dart';
import 'package:attendance_app/utils/validators.dart';

void main() {
  group('Validators Tests', () {
    test('required validator rejects empty and whitespace', () {
      expect(Validators.required(''), isNotNull);
      expect(Validators.required('   '), isNotNull);
      expect(Validators.required('Ahmad'), isNull);
    });

    test('email validator checks format', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('bukan-email'), isNotNull);
      expect(Validators.email('user@domain'), isNotNull);
      expect(Validators.email('ahmad@smartattendance.id'), isNull);
    });

    test('password and confirmPassword validators', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
      expect(Validators.confirmPassword('123456', '654321'), isNotNull);
      expect(Validators.confirmPassword('123456', '123456'), isNull);
    });

    test('phone validator allows optional empty and validates format', () {
      expect(Validators.phone(''), isNull);
      expect(Validators.phone(null), isNull);
      expect(Validators.phone('123'), isNotNull);
      expect(Validators.phone('081234567890'), isNull);
    });
  });

  group('UserModel Tests', () {
    test('role helpers and fromMap work correctly', () {
      final now = DateTime(2026, 12, 1, 8, 0);
      final user = UserModel.fromMap({
        'uid': 'u1',
        'displayName': 'Budi',
        'email': 'budi@example.com',
        'phone': '08123456789',
        'role': 'admin',
        'createdAt': Timestamp.fromDate(now),
      }, 'u1');

      expect(user.isAdmin, isTrue);
      expect(user.isParticipant, isFalse);
      expect(user.displayName, 'Budi');
      expect(user.createdAt, now);

      final participant = user.copyWith(role: 'participant');
      expect(participant.isParticipant, isTrue);
      expect(participant.isAdmin, isFalse);
    });
  });

  group('AttendanceSessionModel Tests', () {
    AttendanceSessionModel buildSession({
      DateTime? base,
      String status = 'published',
      DateTime? overrideEndAt,
      DateTime? overrideCheckInClose,
      DateTime? overrideCheckOutDue,
    }) {
      final t = base ?? DateTime(2026, 12, 1, 8, 0);
      return AttendanceSessionModel(
        id: 'sess_1',
        title: 'Workshop Flutter',
        description: 'Belajar Flutter',
        location: 'Lab 1',
        startAt: t,
        endAt: overrideEndAt ?? t.add(const Duration(hours: 4)),
        checkInOpensAt: t.subtract(const Duration(hours: 1)),
        checkInOnTimeUntil: t,
        checkInClosesAt: overrideCheckInClose ?? t.add(const Duration(hours: 1)),
        checkOutOpensAt: t.add(const Duration(hours: 3, minutes: 30)),
        checkOutDueAt: overrideCheckOutDue ?? t.add(const Duration(hours: 4)),
        checkOutClosesAt: t.add(const Duration(hours: 4, minutes: 30)),
        status: status,
        createdBy: 'admin_1',
      );
    }

    test('validateSchedule passes for valid schedule', () {
      expect(buildSession().validateSchedule(), isNull);
    });

    test('validateSchedule rejects endAt before startAt', () {
      final t = DateTime(2026, 12, 1, 8, 0);
      final bad = buildSession(
        base: t,
        overrideEndAt: t.subtract(const Duration(minutes: 10)),
      );
      expect(bad.validateSchedule(), isNotNull);
    });

    test('validateSchedule rejects checkInClosesAt before checkInOnTimeUntil', () {
      final t = DateTime(2026, 12, 1, 8, 0);
      final bad = buildSession(
        base: t,
        overrideCheckInClose: t.subtract(const Duration(minutes: 5)),
      );
      expect(bad.validateSchedule(), isNotNull);
    });

    test('timingStatusLabel reflects cancelled and completed status', () {
      expect(buildSession(status: 'cancelled').timingStatusLabel, 'Dibatalkan');
      expect(buildSession(status: 'completed').timingStatusLabel, 'Selesai');
    });

    test('timingStatusLabel reflects active check-in window', () {
      final now = DateTime.now();
      final activeCheckIn = AttendanceSessionModel(
        id: 's_active',
        title: 'Sesi Aktif',
        description: 'Desc',
        location: 'Lab',
        startAt: now,
        endAt: now.add(const Duration(hours: 3)),
        checkInOpensAt: now.subtract(const Duration(minutes: 15)),
        checkInOnTimeUntil: now.add(const Duration(minutes: 15)),
        checkInClosesAt: now.add(const Duration(minutes: 45)),
        checkOutOpensAt: now.add(const Duration(hours: 2, minutes: 30)),
        checkOutDueAt: now.add(const Duration(hours: 3)),
        checkOutClosesAt: now.add(const Duration(hours: 3, minutes: 30)),
        status: 'published',
        createdBy: 'admin_1',
      );
      expect(activeCheckIn.timingStatusLabel, 'Check-in Dibuka');
    });
  });

  group('AttendanceRecordModel Tests', () {
    test('buildDocId produces deterministic sessionId_uid format', () {
      expect(AttendanceRecordModel.buildDocId('sess_01', 'user_99'), 'sess_01_user_99');
    });

    test('fromMap and status getters handle on_time, late, and not_yet', () {
      final checkIn = DateTime(2026, 12, 1, 8, 15);
      final record = AttendanceRecordModel.fromMap({
        'sessionId': 'sess_01',
        'participantUid': 'user_99',
        'participantName': 'Ahmad',
        'checkInAt': Timestamp.fromDate(checkIn),
        'checkInStatus': 'late',
        'checkInPhotoPath': 'attendance_photos/sess_01_user_99_checkin',
        'checkOutAt': null,
        'checkOutStatus': 'not_yet',
        'checkOutPhotoPath': null,
      }, 'sess_01_user_99');

      expect(record.hasCheckedIn, isTrue);
      expect(record.hasCheckedOut, isFalse);
      expect(record.isCheckInLate, isTrue);
      expect(record.isCheckInOnTime, isFalse);
      expect(record.checkOutStatus, 'not_yet');
    });
  });
}

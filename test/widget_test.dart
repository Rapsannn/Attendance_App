import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:attendance_app/main.dart';
import 'package:attendance_app/screens/auth/login_screen.dart';
import 'package:attendance_app/screens/splash_screen.dart';
import 'package:attendance_app/widgets/attendance_status_badge.dart';
import 'package:attendance_app/widgets/state_indicators.dart';

void main() {
  testWidgets('Smart Attendance smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const SmartAttendanceApp(
        home: SplashScreen(nextScreen: LoginScreen()),
      ),
    );
    expect(find.text('Smart Attendance'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pumpAndSettle();

    expect(find.text('Selamat Datang Kembali!'), findsOneWidget);
  });

  testWidgets('LoginScreen validates empty fields and navigates to Register',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const SmartAttendanceApp(home: LoginScreen()),
    );

    // Tekan tombol Masuk tanpa mengisi form
    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);

    // Navigasi ke RegisterScreen
    await tester.tap(find.text('Daftar Sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Buat Akun Baru'), findsOneWidget);
  });

  testWidgets('Reusable badges and state indicators render properly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              AttendanceStatusBadge(status: 'on_time'),
              AttendanceStatusBadge(status: 'late'),
              AttendanceStatusBadge(status: 'not_yet'),
              AttendanceStatusBadge(status: 'published', isSessionStatus: true),
              AppEmptyState(
                title: 'Data Kosong',
                description: 'Belum ada data tersedia',
              ),
              AppErrorState(message: 'Koneksi terputus'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Tepat Waktu'), findsOneWidget);
    expect(find.text('Terlambat'), findsOneWidget);
    expect(find.text('Belum Checkout'), findsOneWidget);
    expect(find.text('Published'), findsOneWidget);
    expect(find.text('Data Kosong'), findsOneWidget);
    expect(find.text('Koneksi terputus'), findsOneWidget);
  });
}

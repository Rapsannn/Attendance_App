import 'package:flutter/material.dart';
import '../../models/attendance_record_model.dart';
import '../../models/attendance_session_model.dart';
import '../../models/user_model.dart';
import '../../services/firestore_service.dart';
import '../../utils/dummy_data.dart';
import '../../widgets/session_card.dart';
import '../../widgets/state_indicators.dart';
import '../history/history_screen.dart';
import '../profile/profile_screen.dart';
import '../session/session_detail_screen.dart';
import '../session/session_list_screen.dart';

/// Dashboard Utama untuk Pengguna dengan Role Peserta (Participant, Terintegrasi Cloud Firestore)
class ParticipantHomeScreen extends StatefulWidget {
  final UserModel? user;

  const ParticipantHomeScreen({super.key, this.user});

  @override
  State<ParticipantHomeScreen> createState() => _ParticipantHomeScreenState();
}

class _ParticipantHomeScreenState extends State<ParticipantHomeScreen> {
  int _currentIndex = 0;
  final FirestoreService _firestoreService = FirestoreService();

  @override
  Widget build(BuildContext context) {
    final currentUser = widget.user ?? DummyData().currentUser;

    final screens = [
      _buildHomeTab(currentUser),
      const SessionListScreen(isAdminView: false),
      HistoryScreen(participantUid: currentUser.uid),
      ProfileScreen(user: widget.user),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Colors.grey.shade200, width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          backgroundColor: Colors.white,
          elevation: 0,
          onDestinationSelected: (index) {
            setState(() => _currentIndex = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.event_outlined),
              selectedIcon: Icon(Icons.event),
              label: 'Sesi',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history),
              label: 'Riwayat',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeTab(UserModel user) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
              child: Text(
                user.displayName.isNotEmpty
                    ? user.displayName.substring(0, 1).toUpperCase()
                    : 'U',
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Halo, ${user.displayName}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Text(
                    'Peserta Smart Attendance',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: StreamBuilder<List<AttendanceRecordModel>>(
        stream: _firestoreService.streamRecordsForUser(user.uid),
        builder: (context, recordsSnapshot) {
          final userRecords = recordsSnapshot.data ?? [];
          final totalHadir = userRecords.length;
          final tepatWaktu = userRecords.where((r) => r.isCheckInOnTime).length;
          final terlambat = userRecords.where((r) => r.isCheckInLate).length;

          return StreamBuilder<List<AttendanceSessionModel>>(
            stream: _firestoreService.streamPublishedSessions(),
            builder: (context, sessionsSnapshot) {
              if (sessionsSnapshot.connectionState == ConnectionState.waiting &&
                  !sessionsSnapshot.hasData) {
                return const AppLoadingIndicator(
                  message: 'Memuat beranda...',
                );
              }

              if (sessionsSnapshot.hasError) {
                return AppErrorState(
                  message: 'Gagal memuat sesi dari database.',
                  onRetry: () => setState(() {}),
                );
              }

              final publishedSessions = sessionsSnapshot.data ?? [];

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Banner Statistik Presensi
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            theme.colorScheme.primary,
                            const Color(0xFF0284C7),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: theme.colorScheme.primary
                                .withValues(alpha: 0.25),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Ringkasan Kehadiran Anda',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildSummaryStatItem(
                                'Total Hadir',
                                '$totalHadir',
                                Icons.check_circle_outline,
                              ),
                              Container(
                                height: 36,
                                width: 1,
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                              _buildSummaryStatItem(
                                'Tepat Waktu',
                                '$tepatWaktu',
                                Icons.timer_outlined,
                              ),
                              Container(
                                height: 36,
                                width: 1,
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                              _buildSummaryStatItem(
                                'Terlambat',
                                '$terlambat',
                                Icons.warning_amber_rounded,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Header Sesi Tersedia
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Sesi Presensi Tersedia',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _currentIndex = 1),
                            child: const Text('Lihat Semua'),
                          ),
                        ],
                      ),
                    ),

                    if (publishedSessions.isEmpty)
                      const AppEmptyState(
                        title: 'Belum Ada Sesi',
                        description:
                            'Saat ini belum ada sesi presensi yang dipublikasikan oleh admin.',
                        icon: Icons.event_busy_outlined,
                      )
                    else
                      ...publishedSessions.take(3).map(
                        (session) => SessionCard(
                          session: session,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => SessionDetailScreen(
                                  sessionId: session.id,
                                  isAdmin: false,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildSummaryStatItem(String title, String count, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white.withValues(alpha: 0.9), size: 20),
        const SizedBox(height: 6),
        Text(
          count,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          title,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

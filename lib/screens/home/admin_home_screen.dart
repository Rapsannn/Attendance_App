import 'package:flutter/material.dart';
import '../../models/attendance_record_model.dart';
import '../../models/attendance_session_model.dart';
import '../../models/user_model.dart';
import '../../services/firestore_service.dart';
import '../../utils/dummy_data.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/session_card.dart';
import '../../widgets/state_indicators.dart';
import '../profile/profile_screen.dart';
import '../session/session_detail_screen.dart';
import '../session/session_form_screen.dart';
import '../session/session_list_screen.dart';
import '../session/session_monitor_screen.dart';

/// Dashboard Utama untuk Pengguna dengan Role Admin (Terintegrasi Cloud Firestore)
class AdminHomeScreen extends StatefulWidget {
  final UserModel? user;

  const AdminHomeScreen({super.key, this.user});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _currentIndex = 0;
  final FirestoreService _firestoreService = FirestoreService();

  @override
  Widget build(BuildContext context) {
    final screens = [
      _buildAdminHomeTab(),
      const SessionListScreen(isAdminView: true),
      _buildAllMonitoringTab(),
      ProfileScreen(user: widget.user),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      floatingActionButton: _currentIndex == 0 || _currentIndex == 1
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const SessionFormScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Sesi Baru'),
            )
          : null,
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
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Kelola Sesi',
            ),
            NavigationDestination(
              icon: Icon(Icons.analytics_outlined),
              selectedIcon: Icon(Icons.analytics),
              label: 'Monitoring',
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

  Widget _buildAdminHomeTab() {
    final user = widget.user ?? DummyData().currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: Colors.purple.shade50,
              child: Text(
                user.displayName.isNotEmpty
                    ? user.displayName.substring(0, 1).toUpperCase()
                    : 'A',
                style: TextStyle(
                  color: Colors.purple.shade700,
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
                    user.displayName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Text(
                    'Panel Administrator',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.purple,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: StreamBuilder<List<AttendanceSessionModel>>(
        stream: _firestoreService.streamAllSessions(),
        builder: (context, sessionsSnapshot) {
          if (sessionsSnapshot.connectionState == ConnectionState.waiting &&
              !sessionsSnapshot.hasData) {
            return const AppLoadingIndicator(
              message: 'Memuat data dashboard...',
            );
          }

          if (sessionsSnapshot.hasError) {
            return AppErrorState(
              message: 'Gagal memuat sesi dari Firestore.',
              onRetry: () => setState(() {}),
            );
          }

          final sessions = sessionsSnapshot.data ?? [];
          final publishedCount = sessions.where((s) => s.isPublished).length;
          final draftCount = sessions.where((s) => s.isDraft).length;

          return StreamBuilder<List<AttendanceRecordModel>>(
            stream: _firestoreService.streamAllRecords(),
            builder: (context, recordsSnapshot) {
              final totalRecords = recordsSnapshot.data?.length ?? 0;

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Grid Ringkasan Data Admin
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              _buildMetricCard(
                                title: 'Total Sesi',
                                value: '${sessions.length}',
                                icon: Icons.event,
                                color: Colors.blue,
                              ),
                              const SizedBox(width: 12),
                              _buildMetricCard(
                                title: 'Sesi Published',
                                value: '$publishedCount',
                                icon: Icons.public,
                                color: Colors.teal,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _buildMetricCard(
                                title: 'Sesi Draft',
                                value: '$draftCount',
                                icon: Icons.edit_document,
                                color: Colors.amber,
                              ),
                              const SizedBox(width: 12),
                              _buildMetricCard(
                                title: 'Presensi Masuk',
                                value: '$totalRecords',
                                icon: Icons.how_to_reg,
                                color: Colors.indigo,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Aksi Cepat
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: CustomButton(
                              text: 'Buat Sesi Baru',
                              icon: Icons.add_circle_outline,
                              height: 46,
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const SessionFormScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: CustomButton(
                              text: 'Semua Sesi',
                              icon: Icons.list_alt_rounded,
                              type: CustomButtonType.outlined,
                              height: 46,
                              onPressed: () => setState(() => _currentIndex = 1),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Daftar Sesi Terkini
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Sesi Terkini',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _currentIndex = 1),
                            child: const Text('Kelola Semua'),
                          ),
                        ],
                      ),
                    ),

                    if (sessions.isEmpty)
                      const AppEmptyState(
                        title: 'Belum Ada Sesi',
                        description:
                            'Anda belum membuat sesi presensi. Tekan "Buat Sesi Baru" untuk memulai.',
                        icon: Icons.event_note_outlined,
                      )
                    else
                      ...sessions.take(4).map(
                        (session) => SessionCard(
                          session: session,
                          showAdminStatus: true,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => SessionDetailScreen(
                                  sessionId: session.id,
                                  isAdmin: true,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 72),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildAllMonitoringTab() {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Pilih Sesi untuk Dimonitor'),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: StreamBuilder<List<AttendanceSessionModel>>(
        stream: _firestoreService.streamAllSessions(),
        builder: (context, sessionsSnapshot) {
          if (sessionsSnapshot.connectionState == ConnectionState.waiting &&
              !sessionsSnapshot.hasData) {
            return const AppLoadingIndicator(
              message: 'Memuat daftar sesi...',
            );
          }

          if (sessionsSnapshot.hasError) {
            return AppErrorState(
              message: 'Gagal memuat sesi untuk monitoring.',
              onRetry: () => setState(() {}),
            );
          }

          final sessions = sessionsSnapshot.data ?? [];
          if (sessions.isEmpty) {
            return const AppEmptyState(
              title: 'Belum Ada Sesi',
              description: 'Buat sesi terlebih dahulu untuk memonitor presensi peserta.',
              icon: Icons.analytics_outlined,
            );
          }

          return StreamBuilder<List<AttendanceRecordModel>>(
            stream: _firestoreService.streamAllRecords(),
            builder: (context, recordsSnapshot) {
              final records = recordsSnapshot.data ?? [];
              final countBySession = <String, int>{};
              for (final rec in records) {
                countBySession[rec.sessionId] =
                    (countBySession[rec.sessionId] ?? 0) + 1;
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: sessions.length,
                itemBuilder: (context, index) {
                  final session = sessions[index];
                  final count = countBySession[session.id] ?? 0;

                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    elevation: 0,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      title: Text(
                        session.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      subtitle: Text(
                        '${session.location} • Status: ${session.status}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$count Hadir',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.arrow_forward_ios,
                            size: 14,
                            color: Colors.grey,
                          ),
                        ],
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => SessionMonitorScreen(
                              sessionId: session.id,
                              session: session,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required MaterialColor color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color.shade700, size: 22),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

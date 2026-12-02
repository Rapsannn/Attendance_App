import 'package:flutter/material.dart';
import '../../models/attendance_record_model.dart';
import '../../models/attendance_session_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/date_helper.dart';
import '../../utils/dummy_data.dart';
import '../../widgets/attendance_status_badge.dart';
import '../../widgets/state_indicators.dart';
import '../attendance/attendance_detail_screen.dart';

/// Halaman Riwayat Presensi Pribadi Pengguna (Participant, Terintegrasi Cloud Firestore)
class HistoryScreen extends StatefulWidget {
  final String? participantUid;

  const HistoryScreen({super.key, this.participantUid});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();
  String _selectedFilter = 'all';

  String get _uid =>
      widget.participantUid ??
      _authService.currentUser?.uid ??
      DummyData().currentUser.uid;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Riwayat Presensi'),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: StreamBuilder<List<AttendanceSessionModel>>(
        stream: _firestoreService.streamPublishedSessions(),
        builder: (context, sessionsSnapshot) {
          final sessionMap = <String, AttendanceSessionModel>{
            for (final s in (sessionsSnapshot.data ?? [])) s.id: s,
          };

          return StreamBuilder<List<AttendanceRecordModel>>(
            stream: _firestoreService.streamRecordsForUser(_uid),
            builder: (context, recordsSnapshot) {
              if (recordsSnapshot.connectionState == ConnectionState.waiting &&
                  !recordsSnapshot.hasData) {
                return const AppLoadingIndicator(
                  message: 'Memuat riwayat presensi...',
                );
              }

              if (recordsSnapshot.hasError) {
                return AppErrorState(
                  message: 'Gagal memuat riwayat presensi Anda.',
                  onRetry: () => setState(() {}),
                );
              }

              final userRecords = recordsSnapshot.data ?? [];

              List<AttendanceRecordModel> filteredList;
              if (_selectedFilter == 'on_time') {
                filteredList =
                    userRecords.where((r) => r.isCheckInOnTime).toList();
              } else if (_selectedFilter == 'late') {
                filteredList =
                    userRecords.where((r) => r.isCheckInLate).toList();
              } else if (_selectedFilter == 'not_yet') {
                filteredList =
                    userRecords.where((r) => !r.hasCheckedOut).toList();
              } else {
                filteredList = userRecords;
              }

              return Column(
                children: [
                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        _buildFilterChip('Semua (${userRecords.length})', 'all'),
                        const SizedBox(width: 8),
                        _buildFilterChip('Tepat Waktu', 'on_time'),
                        const SizedBox(width: 8),
                        _buildFilterChip('Terlambat', 'late'),
                        const SizedBox(width: 8),
                        _buildFilterChip('Belum Checkout', 'not_yet'),
                      ],
                    ),
                  ),

                  // Daftar Riwayat
                  Expanded(
                    child: filteredList.isEmpty
                        ? const AppEmptyState(
                            title: 'Belum Ada Riwayat',
                            description:
                                'Anda belum memiliki riwayat presensi yang sesuai dengan kategori ini.',
                            icon: Icons.history_toggle_off_outlined,
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            itemCount: filteredList.length,
                            itemBuilder: (context, index) {
                              final rec = filteredList[index];
                              final session = sessionMap[rec.sessionId];

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.grey.shade200,
                                  ),
                                ),
                                child: InkWell(
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            AttendanceDetailScreen(
                                              record: rec,
                                              session: session,
                                            ),
                                      ),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                session?.title ?? 'Sesi Presensi',
                                                style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.bold,
                                                  color: Color(0xFF1E293B),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            AttendanceStatusBadge(
                                              status: rec.checkInStatus,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.calendar_today_outlined,
                                              size: 14,
                                              color: Colors.grey.shade500,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              rec.checkInAt != null
                                                  ? DateHelper.formatShortDate(
                                                      rec.checkInAt!,
                                                    )
                                                  : 'Tanggal tidak tercatat',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: Colors.grey.shade50,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons.login_rounded,
                                                      size: 16,
                                                      color: Colors.green,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      'In: ${rec.checkInAt != null ? DateHelper.formatTime(rec.checkInAt!) : "-"}',
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Expanded(
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      Icons.logout_rounded,
                                                      size: 16,
                                                      color: rec.hasCheckedOut
                                                          ? Colors.indigo
                                                          : Colors.grey,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      'Out: ${rec.checkOutAt != null ? DateHelper.formatTime(rec.checkOutAt!) : "Belum"}',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: rec.hasCheckedOut
                                                            ? const Color(
                                                                0xFF1E293B,
                                                              )
                                                            : Colors.red,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    final theme = Theme.of(context);

    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : Colors.grey.shade700,
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: isSelected,
      selectedColor: theme.colorScheme.primary,
      backgroundColor: Colors.white,
      side: BorderSide(
        color: isSelected ? theme.colorScheme.primary : Colors.grey.shade300,
      ),
      onSelected: (selected) {
        if (selected) {
          setState(() => _selectedFilter = value);
        }
      },
    );
  }
}

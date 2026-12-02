import 'package:flutter/material.dart';
import '../../models/attendance_record_model.dart';
import '../../models/attendance_session_model.dart';
import '../../services/firestore_service.dart';
import '../../utils/date_helper.dart';
import '../../widgets/attendance_status_badge.dart';
import '../../widgets/state_indicators.dart';
import '../attendance/attendance_detail_screen.dart';

/// Halaman Monitoring Presensi Peserta pada Sesi Tertentu (Khusus Admin, Real-time Firestore)
class SessionMonitorScreen extends StatefulWidget {
  final String sessionId;
  final AttendanceSessionModel? session;

  const SessionMonitorScreen({
    super.key,
    required this.sessionId,
    this.session,
  });

  @override
  State<SessionMonitorScreen> createState() => _SessionMonitorScreenState();
}

class _SessionMonitorScreenState extends State<SessionMonitorScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  String _selectedFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Monitoring Presensi'),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: StreamBuilder<AttendanceSessionModel?>(
        stream: _firestoreService.streamSessionById(widget.sessionId),
        initialData: widget.session,
        builder: (context, sessionSnapshot) {
          final session = sessionSnapshot.data ?? widget.session;

          return StreamBuilder<List<AttendanceRecordModel>>(
            stream: _firestoreService.streamRecordsForSession(widget.sessionId),
            builder: (context, recordsSnapshot) {
              if (recordsSnapshot.connectionState == ConnectionState.waiting &&
                  !recordsSnapshot.hasData) {
                return const AppLoadingIndicator(
                  message: 'Memuat data presensi peserta...',
                );
              }

              if (recordsSnapshot.hasError) {
                return AppErrorState(
                  message: 'Gagal memuat data monitoring presensi.',
                  onRetry: () => setState(() {}),
                );
              }

              final records = recordsSnapshot.data ?? [];
              final totalHadir = records.length;
              final tepatWaktu = records.where((r) => r.isCheckInOnTime).length;
              final terlambat = records.where((r) => r.isCheckInLate).length;
              final belumCheckout = records.where((r) => !r.hasCheckedOut).length;

              List<AttendanceRecordModel> filteredList;
              if (_selectedFilter == 'on_time') {
                filteredList = records.where((r) => r.isCheckInOnTime).toList();
              } else if (_selectedFilter == 'late') {
                filteredList = records.where((r) => r.isCheckInLate).toList();
              } else if (_selectedFilter == 'missing_checkout') {
                filteredList = records.where((r) => !r.hasCheckedOut).toList();
              } else {
                filteredList = records;
              }

              return Column(
                children: [
                  // Header Judul Sesi
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    color: Colors.white,
                    child: Row(
                      children: [
                        Icon(
                          Icons.event_note,
                          color: theme.colorScheme.primary,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            session?.title ?? 'Sesi Presensi',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),

                  // Stat Cards Grid
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        _buildStatCard('Total Hadir', '$totalHadir', Colors.blue),
                        const SizedBox(width: 8),
                        _buildStatCard('Tepat Waktu', '$tepatWaktu', Colors.green),
                        const SizedBox(width: 8),
                        _buildStatCard('Terlambat', '$terlambat', Colors.orange),
                        const SizedBox(width: 8),
                        _buildStatCard('Blm Out', '$belumCheckout', Colors.red),
                      ],
                    ),
                  ),

                  // Filter Tab Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        _buildFilterChip('Semua ($totalHadir)', 'all'),
                        const SizedBox(width: 8),
                        _buildFilterChip('Tepat Waktu ($tepatWaktu)', 'on_time'),
                        const SizedBox(width: 8),
                        _buildFilterChip('Terlambat ($terlambat)', 'late'),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          'Belum Checkout ($belumCheckout)',
                          'missing_checkout',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // List Peserta
                  Expanded(
                    child: filteredList.isEmpty
                        ? const AppEmptyState(
                            title: 'Tidak Ada Data',
                            description:
                                'Belum ada data presensi peserta yang sesuai dengan filter ini.',
                            icon: Icons.people_outline,
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            itemCount: filteredList.length,
                            itemBuilder: (context, index) {
                              final rec = filteredList[index];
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
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 22,
                                          backgroundColor: theme
                                              .colorScheme
                                              .primary
                                              .withValues(alpha: 0.1),
                                          child: Text(
                                            rec.participantName.isNotEmpty
                                                ? rec.participantName
                                                    .substring(0, 1)
                                                    .toUpperCase()
                                                : 'P',
                                            style: TextStyle(
                                              color: theme.colorScheme.primary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                rec.participantName,
                                                style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.bold,
                                                  color: Color(0xFF1E293B),
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'In: ${rec.checkInAt != null ? DateHelper.formatTime(rec.checkInAt!) : "-"} • Out: ${rec.checkOutAt != null ? DateHelper.formatTime(rec.checkOutAt!) : "-"}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            AttendanceStatusBadge(
                                              status: rec.checkInStatus,
                                            ),
                                            const SizedBox(height: 4),
                                            if (!rec.hasCheckedOut)
                                              Text(
                                                session != null &&
                                                        DateTime.now().isAfter(
                                                          session
                                                              .checkOutClosesAt,
                                                        )
                                                    ? 'Belum Out (Terlewat)'
                                                    : 'Belum Out',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.red,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              )
                                            else
                                              Text(
                                                rec.isCheckOutLate
                                                    ? 'Out: Terlambat'
                                                    : 'Out: Tepat Waktu',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: rec.isCheckOutLate
                                                      ? Colors.orange.shade800
                                                      : Colors.green.shade700,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(
                                          Icons.arrow_forward_ios,
                                          size: 12,
                                          color: Colors.grey,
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

  Widget _buildStatCard(String label, String value, MaterialColor color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.shade100),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color.shade800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: color.shade700,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
          ],
        ),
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

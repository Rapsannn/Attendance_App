import 'package:flutter/material.dart';
import '../../models/attendance_session_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/session_card.dart';
import '../../widgets/state_indicators.dart';
import 'session_detail_screen.dart';
import 'session_form_screen.dart';

/// Halaman Daftar Sesi Presensi (Terintegrasi Cloud Firestore secara real-time)
class SessionListScreen extends StatefulWidget {
  final bool isAdminView;

  const SessionListScreen({
    super.key,
    this.isAdminView = false,
  });

  @override
  State<SessionListScreen> createState() => _SessionListScreenState();
}

class _SessionListScreenState extends State<SessionListScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  String _selectedFilter = 'all';

  List<AttendanceSessionModel> _filterSessions(
    List<AttendanceSessionModel> sessions,
  ) {
    if (!widget.isAdminView || _selectedFilter == 'all') {
      return sessions;
    }
    return sessions
        .where((s) => s.status.toLowerCase() == _selectedFilter)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final stream = widget.isAdminView
        ? _firestoreService.streamAllSessions()
        : _firestoreService.streamPublishedSessions();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          widget.isAdminView ? 'Kelola Sesi Presensi' : 'Daftar Sesi Tersedia',
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      floatingActionButton: widget.isAdminView
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const SessionFormScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Tambah Sesi'),
            )
          : null,
      body: Column(
        children: [
          // Filter Chips untuk Admin
          if (widget.isAdminView)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  _buildFilterChip('Semua', 'all'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Published', 'published'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Draft', 'draft'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Selesai', 'completed'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Dibatalkan', 'cancelled'),
                ],
              ),
            ),

          // Daftar Sesi dari Firestore
          Expanded(
            child: StreamBuilder<List<AttendanceSessionModel>>(
              stream: stream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const AppLoadingIndicator(
                    message: 'Memuat daftar sesi...',
                  );
                }

                if (snapshot.hasError) {
                  return AppErrorState(
                    message:
                        'Gagal memuat daftar sesi. Periksa koneksi internet dan aturan Firestore.',
                    onRetry: () => setState(() {}),
                  );
                }

                final allSessions = snapshot.data ?? [];
                final sessions = _filterSessions(allSessions);

                if (sessions.isEmpty) {
                  return AppEmptyState(
                    title: 'Belum Ada Sesi',
                    description: widget.isAdminView
                        ? 'Belum ada sesi pada kategori filter ini. Tekan tombol tambah untuk membuat sesi baru.'
                        : 'Saat ini belum ada sesi presensi yang dipublikasikan.',
                    icon: Icons.event_busy_outlined,
                    actionText: widget.isAdminView ? 'Buat Sesi Sekarang' : null,
                    onAction: widget.isAdminView
                        ? () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => const SessionFormScreen(),
                              ),
                            );
                          }
                        : null,
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(top: 8, bottom: 80),
                  itemCount: sessions.length,
                  itemBuilder: (context, index) {
                    final session = sessions[index];
                    return SessionCard(
                      session: session,
                      showAdminStatus: widget.isAdminView,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => SessionDetailScreen(
                              sessionId: session.id,
                              isAdmin: widget.isAdminView,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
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
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 13,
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

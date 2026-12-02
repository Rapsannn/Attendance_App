import 'package:flutter/material.dart';
import '../models/attendance_session_model.dart';
import '../utils/date_helper.dart';
import 'attendance_status_badge.dart';

/// Reusable Card untuk menampilkan ringkasan informasi sesi presensi
class SessionCard extends StatelessWidget {
  final AttendanceSessionModel session;
  final VoidCallback onTap;
  final bool showAdminStatus;

  const SessionCard({
    super.key,
    required this.session,
    required this.onTap,
    this.showAdminStatus = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200, width: 1.2),
      ),
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Judul & Badge Status
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      session.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (showAdminStatus)
                    AttendanceStatusBadge(
                      status: session.status,
                      isSessionStatus: true,
                    )
                  else
                    AttendanceStatusBadge(
                      status: session.timingStatusLabel,
                      isTimingStatus: true,
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Info Lokasi
              Row(
                children: [
                  Icon(Icons.location_on_outlined, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      session.location,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Info Waktu Mulai & Tanggal
              Row(
                children: [
                  Icon(Icons.calendar_today_outlined, size: 15, color: Colors.grey.shade600),
                  const SizedBox(width: 6),
                  Text(
                    DateHelper.formatShortDate(session.startAt),
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.access_time, size: 15, color: Colors.grey.shade600),
                  const SizedBox(width: 6),
                  Text(
                    DateHelper.formatTimeRange(session.startAt, session.endAt),
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              const Divider(height: 1, thickness: 0.8),
              const SizedBox(height: 10),

              // Footer Jadwal Check-in
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Check-in: ${DateHelper.formatTime(session.checkInOpensAt)} - ${DateHelper.formatTime(session.checkInClosesAt)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 13, color: Colors.grey),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

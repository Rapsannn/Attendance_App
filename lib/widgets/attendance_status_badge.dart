import 'package:flutter/material.dart';

/// Reusable Badge untuk menampilkan status kehadiran, status sesi, dan status waktu
class AttendanceStatusBadge extends StatelessWidget {
  final String status;
  final String? label;
  final bool isSessionStatus;
  final bool isTimingStatus;

  const AttendanceStatusBadge({
    super.key,
    required this.status,
    this.label,
    this.isSessionStatus = false,
    this.isTimingStatus = false,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String text = label ?? status;

    if (isSessionStatus) {
      switch (status.toLowerCase()) {
        case 'published':
          bg = Colors.blue.shade50;
          fg = Colors.blue.shade700;
          text = 'Published';
          break;
        case 'draft':
          bg = Colors.amber.shade50;
          fg = Colors.amber.shade900;
          text = 'Draft';
          break;
        case 'completed':
          bg = Colors.green.shade50;
          fg = Colors.green.shade700;
          text = 'Selesai';
          break;
        case 'cancelled':
          bg = Colors.red.shade50;
          fg = Colors.red.shade700;
          text = 'Dibatalkan';
          break;
        default:
          bg = Colors.grey.shade100;
          fg = Colors.grey.shade700;
      }
    } else if (isTimingStatus) {
      switch (status.toLowerCase()) {
        case 'check-in dibuka':
          bg = const Color(0xFFE8F5E9);
          fg = Colors.green.shade800;
          break;
        case 'check-out dibuka':
          bg = Colors.indigo.shade50;
          fg = Colors.indigo.shade700;
          break;
        case 'belum dibuka':
          bg = Colors.amber.shade50;
          fg = Colors.amber.shade800;
          break;
        case 'selesai':
          bg = Colors.grey.shade100;
          fg = Colors.grey.shade700;
          break;
        default:
          bg = Colors.blue.shade50;
          fg = Colors.blue.shade700;
      }
    } else {
      // Status presensi: on_time, late, not_yet
      switch (status.toLowerCase()) {
        case 'on_time':
        case 'tepat waktu':
          bg = Colors.green.shade50;
          fg = Colors.green.shade700;
          text = 'Tepat Waktu';
          break;
        case 'late':
        case 'terlambat':
          bg = Colors.orange.shade50;
          fg = Colors.orange.shade900;
          text = 'Terlambat';
          break;
        case 'not_yet':
        case 'belum checkout':
        case 'belum check-out':
          bg = Colors.red.shade50;
          fg = Colors.red.shade700;
          text = 'Belum Checkout';
          break;
        default:
          bg = Colors.grey.shade100;
          fg = Colors.grey.shade700;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.3), width: 1),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

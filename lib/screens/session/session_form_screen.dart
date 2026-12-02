import 'package:flutter/material.dart';
import '../../models/attendance_session_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/date_helper.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

/// Form Tambah dan Edit Sesi Presensi oleh Admin (Terintegrasi Cloud Firestore)
class SessionFormScreen extends StatefulWidget {
  final AttendanceSessionModel? sessionToEdit;

  const SessionFormScreen({
    super.key,
    this.sessionToEdit,
  });

  @override
  State<SessionFormScreen> createState() => _SessionFormScreenState();
}

class _SessionFormScreenState extends State<SessionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locCtrl = TextEditingController();

  final _firestoreService = FirestoreService();
  final _authService = AuthService();

  late DateTime _startDate;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  late TimeOfDay _checkInOpens;
  late TimeOfDay _checkInOnTimeUntil;
  late TimeOfDay _checkInCloses;
  late TimeOfDay _checkOutOpens;
  late TimeOfDay _checkOutDue;
  late TimeOfDay _checkOutCloses;

  String _status = 'published';
  bool _isLoading = false;

  bool get _isEditing => widget.sessionToEdit != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.sessionToEdit;
    if (existing != null) {
      _titleCtrl.text = existing.title;
      _descCtrl.text = existing.description;
      _locCtrl.text = existing.location;
      _startDate = existing.startAt;
      _startTime = TimeOfDay.fromDateTime(existing.startAt);
      _endTime = TimeOfDay.fromDateTime(existing.endAt);
      _checkInOpens = TimeOfDay.fromDateTime(existing.checkInOpensAt);
      _checkInOnTimeUntil = TimeOfDay.fromDateTime(existing.checkInOnTimeUntil);
      _checkInCloses = TimeOfDay.fromDateTime(existing.checkInClosesAt);
      _checkOutOpens = TimeOfDay.fromDateTime(existing.checkOutOpensAt);
      _checkOutDue = TimeOfDay.fromDateTime(existing.checkOutDueAt);
      _checkOutCloses = TimeOfDay.fromDateTime(existing.checkOutClosesAt);
      _status = existing.status;
    } else {
      final now = DateTime.now();
      _startDate = DateTime(now.year, now.month, now.day);
      _startTime = const TimeOfDay(hour: 8, minute: 0);
      _endTime = const TimeOfDay(hour: 12, minute: 0);
      _checkInOpens = const TimeOfDay(hour: 7, minute: 0);
      _checkInOnTimeUntil = const TimeOfDay(hour: 8, minute: 0);
      _checkInCloses = const TimeOfDay(hour: 9, minute: 0);
      _checkOutOpens = const TimeOfDay(hour: 11, minute: 30);
      _checkOutDue = const TimeOfDay(hour: 12, minute: 0);
      _checkOutCloses = const TimeOfDay(hour: 12, minute: 30);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locCtrl.dispose();
    super.dispose();
  }

  DateTime _combineDateAndTime(DateTime date, TimeOfDay time) {
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _pickTime(TimeOfDay initial, ValueChanged<TimeOfDay> onSelected) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked != null) {
      setState(() => onSelected(picked));
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final startAt = _combineDateAndTime(_startDate, _startTime);
    final endAt = _combineDateAndTime(_startDate, _endTime);
    final inOpen = _combineDateAndTime(_startDate, _checkInOpens);
    final inDue = _combineDateAndTime(_startDate, _checkInOnTimeUntil);
    final inClose = _combineDateAndTime(_startDate, _checkInCloses);
    final outOpen = _combineDateAndTime(_startDate, _checkOutOpens);
    final outDue = _combineDateAndTime(_startDate, _checkOutDue);
    final outClose = _combineDateAndTime(_startDate, _checkOutCloses);

    final candidate = _isEditing
        ? widget.sessionToEdit!.copyWith(
            title: _titleCtrl.text.trim(),
            description: _descCtrl.text.trim(),
            location: _locCtrl.text.trim(),
            startAt: startAt,
            endAt: endAt,
            checkInOpensAt: inOpen,
            checkInOnTimeUntil: inDue,
            checkInClosesAt: inClose,
            checkOutOpensAt: outOpen,
            checkOutDueAt: outDue,
            checkOutClosesAt: outClose,
            status: _status,
          )
        : AttendanceSessionModel(
            id: '',
            title: _titleCtrl.text.trim(),
            description: _descCtrl.text.trim(),
            location: _locCtrl.text.trim(),
            startAt: startAt,
            endAt: endAt,
            checkInOpensAt: inOpen,
            checkInOnTimeUntil: inDue,
            checkInClosesAt: inClose,
            checkOutOpensAt: outOpen,
            checkOutDueAt: outDue,
            checkOutClosesAt: outClose,
            status: _status,
            createdBy: _authService.currentUser?.uid ?? '',
          );

    // Validasi urutan waktu sesuai ketentuan PRD
    final scheduleError = candidate.validateSchedule();
    if (scheduleError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(scheduleError), backgroundColor: Colors.red.shade600),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_isEditing) {
        await _firestoreService.updateSession(candidate);
      } else {
        await _firestoreService.createSession(candidate);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Sesi berhasil diperbarui' : 'Sesi berhasil dibuat'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red.shade600),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusOptions = <DropdownMenuItem<String>>[
      const DropdownMenuItem(value: 'published', child: Text('Published (Dapat dilihat peserta)')),
      const DropdownMenuItem(value: 'draft', child: Text('Draft (Hanya tersimpan di admin)')),
      if (_isEditing) ...[
        const DropdownMenuItem(value: 'completed', child: Text('Completed (Sesi selesai)')),
        const DropdownMenuItem(value: 'cancelled', child: Text('Cancelled (Sesi dibatalkan)')),
      ],
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Sesi' : 'Tambah Sesi Baru'),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              offset: const Offset(0, -4),
              blurRadius: 10,
            ),
          ],
        ),
        child: SafeArea(
          child: CustomButton(
            text: _isEditing ? 'Simpan Perubahan' : 'Buat Sesi',
            isLoading: _isLoading,
            onPressed: _handleSave,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Info Umum
              _buildSectionCard(
                title: 'Informasi Umum',
                icon: Icons.info_outline,
                children: [
                  CustomTextField(
                    controller: _titleCtrl,
                    label: 'Judul / Nama Sesi',
                    hint: 'Contoh: Workshop Pemrograman Mobile',
                    validator: (v) => Validators.required(v, 'Judul wajib diisi'),
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: _descCtrl,
                    label: 'Deskripsi Acara',
                    hint: 'Tulis penjelasan kegiatan...',
                    maxLines: 3,
                    validator: (v) => Validators.required(v, 'Deskripsi wajib diisi'),
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: _locCtrl,
                    label: 'Lokasi Acara',
                    hint: 'Contoh: Lab Komputer 3 / Daring',
                    prefixIcon: Icons.location_on_outlined,
                    validator: (v) => Validators.required(v, 'Lokasi wajib diisi'),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Status Publikasi',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF333333)),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _status,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: statusOptions,
                    onChanged: (v) {
                      if (v != null) setState(() => _status = v);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Tanggal & Waktu Acara
              _buildSectionCard(
                title: 'Jadwal Pelaksanaan',
                icon: Icons.calendar_month_outlined,
                children: [
                  _buildPickerTile(
                    label: 'Tanggal Kegiatan',
                    value: DateHelper.formatFullDate(_startDate),
                    icon: Icons.calendar_today,
                    onTap: _pickDate,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildPickerTile(
                          label: 'Waktu Mulai',
                          value: _formatTimeOfDay(_startTime),
                          icon: Icons.schedule,
                          onTap: () => _pickTime(_startTime, (t) => _startTime = t),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildPickerTile(
                          label: 'Waktu Selesai',
                          value: _formatTimeOfDay(_endTime),
                          icon: Icons.schedule,
                          onTap: () => _pickTime(_endTime, (t) => _endTime = t),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Waktu Check-in
              _buildSectionCard(
                title: 'Pengaturan Waktu Check-in',
                icon: Icons.login_rounded,
                children: [
                  _buildPickerTile(
                    label: 'Check-in Dibuka',
                    value: _formatTimeOfDay(_checkInOpens),
                    icon: Icons.access_time,
                    onTap: () => _pickTime(_checkInOpens, (t) => _checkInOpens = t),
                  ),
                  const SizedBox(height: 10),
                  _buildPickerTile(
                    label: 'Batas Tepat Waktu (On-Time)',
                    value: _formatTimeOfDay(_checkInOnTimeUntil),
                    icon: Icons.timer_outlined,
                    onTap: () => _pickTime(_checkInOnTimeUntil, (t) => _checkInOnTimeUntil = t),
                  ),
                  const SizedBox(height: 10),
                  _buildPickerTile(
                    label: 'Check-in Ditutup',
                    value: _formatTimeOfDay(_checkInCloses),
                    icon: Icons.lock_clock_outlined,
                    onTap: () => _pickTime(_checkInCloses, (t) => _checkInCloses = t),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Waktu Check-out
              _buildSectionCard(
                title: 'Pengaturan Waktu Check-out',
                icon: Icons.logout_rounded,
                children: [
                  _buildPickerTile(
                    label: 'Check-out Dibuka',
                    value: _formatTimeOfDay(_checkOutOpens),
                    icon: Icons.access_time,
                    onTap: () => _pickTime(_checkOutOpens, (t) => _checkOutOpens = t),
                  ),
                  const SizedBox(height: 10),
                  _buildPickerTile(
                    label: 'Batas Waktu Checkout (Due)',
                    value: _formatTimeOfDay(_checkOutDue),
                    icon: Icons.timer_outlined,
                    onTap: () => _pickTime(_checkOutDue, (t) => _checkOutDue = t),
                  ),
                  const SizedBox(height: 10),
                  _buildPickerTile(
                    label: 'Check-out Ditutup',
                    value: _formatTimeOfDay(_checkOutCloses),
                    icon: Icons.lock_clock_outlined,
                    onTap: () => _pickTime(_checkOutCloses, (t) => _checkOutCloses = t),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildPickerTile({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: Colors.grey.shade600),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.keyboard_arrow_down, size: 18, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  String _formatTimeOfDay(TimeOfDay tod) {
    final hour = tod.hour.toString().padLeft(2, '0');
    final minute = tod.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

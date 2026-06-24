import 'package:flutter/material.dart';
import 'package:presen_app/core/services/attendance_local_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DateTime _selectedMonth = DateTime.now();

  static const Color primaryBlue = Color(0xFF174EA6);
  static const Color backgroundColor = Color(0xFFF4F8FF);
  static const Color greenColor = Color(0xFF22C55E);
  static const Color orangeColor = Color(0xFFF59E0B);
  static const Color redColor = Color(0xFFEF4444);
  static const Color textDark = Color(0xFF101828);

  Future<List<AttendanceDayRecord>> _loadRecords() {
    return AttendanceLocalService.getFilledMonthRecords(
      _selectedMonth.year,
      _selectedMonth.month,
    );
  }

  Future<AttendanceMonthSummary> _loadSummary() {
    return AttendanceLocalService.getMonthSummary(
      _selectedMonth.year,
      _selectedMonth.month,
    );
  }

  void _previousMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
    });
  }

  Color _statusColor(AttendanceDayRecord record) {
    if (record.status == 'tidak_hadir') return redColor;
    if (record.status == 'terlambat') return orangeColor;
    if (record.hasCheckIn) return greenColor;
    return Colors.grey;
  }

  IconData _statusIcon(AttendanceDayRecord record) {
    if (record.status == 'tidak_hadir') return Icons.close_rounded;
    if (record.status == 'terlambat') return Icons.warning_amber_rounded;
    return Icons.check_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Riwayat Presensi',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 21),
        ),
      ),
      body: FutureBuilder<List<dynamic>>(
        future: Future.wait<dynamic>([_loadRecords(), _loadSummary()]),
        builder: (context, snapshot) {
          final records = snapshot.hasData
              ? snapshot.data![0] as List<AttendanceDayRecord>
              : <AttendanceDayRecord>[];

          final summary = snapshot.hasData
              ? snapshot.data![1] as AttendanceMonthSummary
              : const AttendanceMonthSummary(
                  hadir: 0,
                  terlambat: 0,
                  tidakHadir: 0,
                );

          return RefreshIndicator(
            onRefresh: () async {
              setState(() {});
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildMonthHeader(summary),
                  const SizedBox(height: 24),
                  const Text(
                    'Data Absensi',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (records.isEmpty)
                    _buildEmptyState()
                  else
                    Column(children: records.map(_buildHistoryItem).toList()),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMonthHeader(AttendanceMonthSummary summary) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: _previousMonth,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  '${AttendanceLocalService.monthName(_selectedMonth.month)} ${_selectedMonth.year}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: textDark,
                  ),
                ),
              ),
              IconButton(
                onPressed: _nextMonth,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _buildSummaryItem('${summary.hadir}', 'Hadir', greenColor),
              _buildSummaryItem('${summary.terlambat}', 'Telat', orangeColor),
              _buildSummaryItem(
                '${summary.tidakHadir}',
                'Tidak Hadir',
                redColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String value, String label, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryItem(AttendanceDayRecord record) {
    final color = _statusColor(record);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x10000000)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withAlpha(28),
                  shape: BoxShape.circle,
                ),
                child: Icon(_statusIcon(record), color: color, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  AttendanceLocalService.fullDate(record.date),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: textDark,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: color.withAlpha(28),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  record.statusLabel,
                  style: TextStyle(
                    fontSize: 11,
                    color: color,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildTimeBox(
                title: 'Masuk',
                value:
                    '${AttendanceLocalService.formatTime(record.checkInTime)} WIB',
                icon: Icons.login_rounded,
              ),
              const SizedBox(width: 12),
              _buildTimeBox(
                title: 'Pulang',
                value:
                    '${AttendanceLocalService.formatTime(record.checkOutTime)} WIB',
                icon: Icons.logout_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimeBox({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, color: primaryBlue, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black45,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: textDark,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Column(
        children: [
          Icon(Icons.history_rounded, size: 56, color: Colors.grey),
          SizedBox(height: 12),
          Text(
            'Belum ada riwayat presensi.',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }
}

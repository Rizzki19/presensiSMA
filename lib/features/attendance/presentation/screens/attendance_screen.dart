import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:presen_app/core/services/attendance_local_service.dart';
import 'package:presen_app/core/services/profile_local_service.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  static const Color primaryBlue = Color(0xFF174EA6);
  static const Color backgroundColor = Color(0xFFF4F8FF);
  static const Color greenColor = Color(0xFF22C55E);
  static const Color orangeColor = Color(0xFFF59E0B);
  static const Color redColor = Color(0xFFEF4444);
  static const Color textDark = Color(0xFF101828);

  ProfileLocalData? _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await ProfileLocalService.getProfileOrGuest();

    if (!mounted) return;

    setState(() {
      _profile = profile;
    });
  }

  Future<void> _refresh() async {
    await _loadProfile();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isAdmin = _profile?.role == 'admin';

    return Scaffold(
      backgroundColor: backgroundColor,
      body: FutureBuilder<List<dynamic>>(
        future: Future.wait<dynamic>([
          AttendanceLocalService.getTodayRecord(),
          AttendanceLocalService.getMonthSummary(now.year, now.month),
        ]),
        builder: (context, snapshot) {
          final today = snapshot.hasData
              ? snapshot.data![0] as AttendanceDayRecord
              : null;

          final summary = snapshot.hasData
              ? snapshot.data![1] as AttendanceMonthSummary
              : const AttendanceMonthSummary(
                  hadir: 0,
                  terlambat: 0,
                  tidakHadir: 0,
                );

          return Column(
            children: [
              _buildHeader(),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 26, 24, 120),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Ringkasan Presensi',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: textDark,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildSummaryCard(summary),
                        const SizedBox(height: 28),
                        const Text(
                          'Status Hari Ini',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: textDark,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildStatusCard(today),
                        const SizedBox(height: 28),
                        const Text(
                          'Aksi Cepat',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: textDark,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildActionGrid(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    final profile = _profile;
    final name = profile?.name ?? 'Tamu';
    final position = profile?.position ?? 'Belum Login';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 54, 24, 30),
      decoration: const BoxDecoration(
        color: primaryBlue,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(34),
          bottomRight: Radius.circular(34),
        ),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () async {
              await context.push('/profile');
              await _loadProfile();
            },
            borderRadius: BorderRadius.circular(28),
            child: CircleAvatar(
              radius: 29,
              backgroundColor: Colors.white.withAlpha(38),
              child: const Icon(Icons.person, color: Colors.white, size: 34),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, $name 👋',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Selamat datang kembali!',
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: const Color(0x1FFFFFFF),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.notifications_none,
              color: Colors.white,
              size: 30,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(AttendanceMonthSummary summary) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildStatItem('${summary.hadir}', 'Hadir', greenColor),
          _buildStatItem('${summary.terlambat}', 'Terlambat', orangeColor),
          _buildStatItem('${summary.tidakHadir}', 'Tidak Hadir', redColor),
        ],
      ),
    );
  }

  Widget _buildStatusCard(AttendanceDayRecord? today) {
    final hasCheckIn = today?.hasCheckIn ?? false;
    final hasCheckOut = today?.hasCheckOut ?? false;

    String title = 'Belum Presensi';
    String subtitle = 'Silakan lakukan presensi';
    IconData icon = Icons.info;
    Color iconColor = orangeColor;

    if (hasCheckIn && hasCheckOut) {
      title = 'Hadir Penuh';
      subtitle =
          'Masuk ${AttendanceLocalService.formatTime(today!.checkInTime)} - Pulang ${AttendanceLocalService.formatTime(today.checkOutTime)} WIB';
      icon = Icons.check_circle;
      iconColor = greenColor;
    } else if (hasCheckIn) {
      title = today!.status == 'terlambat' ? 'Terlambat' : 'Sudah Check In';
      subtitle =
          'Check In: ${AttendanceLocalService.formatTime(today.checkInTime)} WIB';
      icon = Icons.check_circle;
      iconColor = today.status == 'terlambat' ? orangeColor : greenColor;
    }

    return InkWell(
      onTap: () async {
        await context.push('/checkin');
        if (mounted) setState(() {});
      },
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0x10000000)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: iconColor.withAlpha(28),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 36),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Colors.black45,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.black26, size: 34),
          ],
        ),
      ),
    );
  }

  Widget _buildActionGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 18,
      crossAxisSpacing: 18,
      childAspectRatio: 1.25,
      children: [
        _buildActionButton(
          title: 'Check In',
          icon: Icons.location_on,
          iconColor: greenColor,
          onTap: () async {
            await context.push('/checkin');
            if (mounted) setState(() {});
          },
        ),
        _buildActionButton(
          title: 'Check Out',
          icon: Icons.logout,
          iconColor: Colors.blue,
          onTap: () async {
            await context.push('/checkout');
            if (mounted) setState(() {});
          },
        ),
        _buildActionButton(
          title: 'History',
          icon: Icons.access_time,
          iconColor: Colors.blue,
          onTap: () {
            context.go('/history');
          },
        ),
        if (isAdmin)
          _buildActionButton(
            title: 'Data Siswa',
            icon: Icons.group,
            iconColor: Colors.purple,
            onTap: () {
              context.go('/students');
            },
          ),
        _buildActionButton(
          title: 'Profil',
          icon: Icons.person_outline,
          iconColor: Colors.blue,
          onTap: () async {
            await context.push('/profile');
            await _loadProfile();
          },
        ),
      ],
    );
  }

  Widget _buildStatItem(String value, String label, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              color: textDark,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required String title,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0x10000000)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06000000),
                blurRadius: 12,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 38, color: iconColor),
              const SizedBox(height: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: textDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

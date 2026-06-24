import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:presen_app/core/services/attendance_local_service.dart';
import 'package:presen_app/core/widgets/app_notify.dart';

class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key});

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  GoogleMapController? _mapController;

  AttendanceDayRecord? _today;
  double? _lastDistance;
  bool _isLoading = false;

  static const Color primaryBlue = Color(0xFF174EA6);
  static const Color backgroundColor = Color(0xFFF4F8FF);
  static const Color successGreen = Color(0xFF22C55E);
  static const Color warningOrange = Color(0xFFF59E0B);
  static const Color dangerRed = Color(0xFFEF4444);
  static const Color textDark = Color(0xFF101828);

  @override
  void initState() {
    super.initState();
    _loadToday();
  }

  Future<void> _loadToday() async {
    final record = await AttendanceLocalService.getTodayRecord();

    if (!mounted) return;

    setState(() {
      _today = record;
      _lastDistance = record.checkInDistance;
    });
  }

  LatLng get _targetLatLng {
    return const LatLng(AttendanceConfig.targetLat, AttendanceConfig.targetLng);
  }

  LatLng get _mapCenter {
    final today = _today;

    if (today?.checkInLat != null && today?.checkInLng != null) {
      return LatLng(today!.checkInLat!, today.checkInLng!);
    }

    return _targetLatLng;
  }

  Set<Marker> get _markers {
    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('target'),
        position: _targetLatLng,
        infoWindow: const InfoWindow(
          title: AttendanceConfig.targetName,
          snippet: 'Titik presensi',
        ),
      ),
    };

    final today = _today;

    if (today?.checkInLat != null && today?.checkInLng != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('check_in'),
          position: LatLng(today!.checkInLat!, today.checkInLng!),
          infoWindow: const InfoWindow(title: 'Lokasi Check In'),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure,
          ),
        ),
      );
    }

    return markers;
  }

  Set<Circle> get _circles {
    return {
      Circle(
        circleId: const CircleId('radius'),
        center: _targetLatLng,
        radius: AttendanceConfig.allowedRadiusMeter,
        strokeWidth: 2,
        strokeColor: successGreen,
        fillColor: successGreen.withAlpha(35),
      ),
    };
  }

  Future<void> _doCheckIn() async {
    final today = _today;

    if (today?.hasCheckIn == true) {
      AppNotify.info(
        context,
        title: 'Sudah Check In',
        message: 'Kamu tidak bisa Check In dua kali dalam satu hari.',
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final position = await AttendanceLocalService.getCurrentPosition();

    if (!mounted) return;

    if (position == null) {
      setState(() {
        _isLoading = false;
      });

      AppNotify.error(
        context,
        title: 'Lokasi Gagal',
        message: 'Aktifkan GPS dan izinkan akses lokasi.',
      );
      return;
    }

    final result = await AttendanceLocalService.checkIn(position);
    final latest = await AttendanceLocalService.getTodayRecord();

    if (!mounted) return;

    setState(() {
      _isLoading = false;
      _today = latest;
      _lastDistance = result.distance;
    });

    await _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(position.latitude, position.longitude),
        17,
      ),
    );

    if (result.success) {
      AppNotify.success(context, title: result.title, message: result.message);
    } else {
      AppNotify.error(context, title: result.title, message: result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = _today;

    final alreadyCheckIn = today?.hasCheckIn == true;
    final isLate = today?.status == 'terlambat';

    final statusTitle = alreadyCheckIn
        ? isLate
              ? 'Check In Terlambat'
              : 'Berhasil Check In'
        : _isLoading
        ? 'Mengambil lokasi...'
        : 'Belum Check In';

    final statusColor = alreadyCheckIn
        ? isLate
              ? warningOrange
              : successGreen
        : textDark;

    final iconColor = alreadyCheckIn
        ? isLate
              ? warningOrange
              : successGreen
        : primaryBlue;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Check In',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    AttendanceLocalService.formatTime(now, withSecond: true),
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'WIB',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black54,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: iconColor.withAlpha(35),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      alreadyCheckIn ? Icons.check : Icons.location_on,
                      size: 58,
                      color: iconColor,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    statusTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (today?.checkInTime != null)
                    Text(
                      'Jam Masuk: ${AttendanceLocalService.formatTime(today!.checkInTime)} WIB',
                      style: const TextStyle(fontSize: 16),
                    ),
                  if (today?.checkInLat != null &&
                      today?.checkInLng != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Lat: ${today!.checkInLat!.toStringAsFixed(7)}, Long: ${today.checkInLng!.toStringAsFixed(7)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                  if (_lastDistance != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Jarak dari titik presensi: ${_lastDistance!.toStringAsFixed(1)} meter',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color:
                            _lastDistance! <=
                                AttendanceConfig.allowedRadiusMeter
                            ? successGreen
                            : dangerRed,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),
            _buildMapCard(),
            const SizedBox(height: 26),
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton.icon(
                onPressed: alreadyCheckIn || _isLoading ? null : _doCheckIn,
                icon: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : Icon(alreadyCheckIn ? Icons.check_circle : Icons.login),
                label: Text(
                  alreadyCheckIn
                      ? 'Sudah Check In'
                      : _isLoading
                      ? 'Memproses...'
                      : 'Check In Sekarang',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade300,
                  disabledForegroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(32),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x11000000)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Lokasi Sekolah',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AttendanceConfig.targetName,
            style: const TextStyle(fontSize: 14, color: Colors.black45),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: 220,
              child: GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: _mapCenter,
                  zoom: 16,
                ),
                onMapCreated: (controller) {
                  _mapController = controller;
                },
                markers: _markers,
                circles: _circles,
                myLocationEnabled: false,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

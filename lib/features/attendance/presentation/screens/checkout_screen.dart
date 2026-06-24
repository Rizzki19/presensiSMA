import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:presen_app/core/services/attendance_local_service.dart';
import 'package:presen_app/core/widgets/app_notify.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  GoogleMapController? _mapController;

  AttendanceDayRecord? _today;
  double? _lastDistance;
  bool _isLoading = false;

  static const Color primaryBlue = Color(0xFF174EA6);
  static const Color backgroundColor = Color(0xFFF4F8FF);
  static const Color successGreen = Color(0xFF22C55E);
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
      _lastDistance = record.checkOutDistance;
    });
  }

  LatLng get _targetLatLng {
    return const LatLng(AttendanceConfig.targetLat, AttendanceConfig.targetLng);
  }

  LatLng get _mapCenter {
    final today = _today;

    if (today?.checkOutLat != null && today?.checkOutLng != null) {
      return LatLng(today!.checkOutLat!, today.checkOutLng!);
    }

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

    if (today?.checkOutLat != null && today?.checkOutLng != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('checkout'),
          position: LatLng(today!.checkOutLat!, today.checkOutLng!),
          infoWindow: const InfoWindow(title: 'Lokasi Check Out'),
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

  Future<void> _doCheckOut() async {
    final today = _today;

    if (today?.hasCheckIn != true) {
      AppNotify.error(
        context,
        title: 'Belum Check In',
        message: 'Kamu harus Check In terlebih dahulu.',
      );
      return;
    }

    if (today?.hasCheckOut == true) {
      AppNotify.info(
        context,
        title: 'Sudah Check Out',
        message: 'Check Out hanya bisa dilakukan satu kali dalam sehari.',
      );
      return;
    }

    if (!AttendanceLocalService.isAfterCheckOutTime(DateTime.now())) {
      AppNotify.error(
        context,
        title: 'Belum Waktu Pulang',
        message: 'Check Out dapat dilakukan setelah 15.30 WIB.',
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

    final result = await AttendanceLocalService.checkOut(position);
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
    final alreadyCheckOut = today?.hasCheckOut == true;

    String title = 'Siap Check Out';
    String subtitle = 'Check Out dapat dilakukan setelah 15.30 WIB';
    IconData icon = Icons.logout;
    Color iconColor = primaryBlue;

    if (!alreadyCheckIn) {
      title = 'Belum Check In';
      subtitle = 'Silakan Check In terlebih dahulu';
      icon = Icons.info;
      iconColor = dangerRed;
    } else if (alreadyCheckOut) {
      title = 'Berhasil Check Out';
      subtitle =
          'Jam Pulang: ${AttendanceLocalService.formatTime(today!.checkOutTime)} WIB';
      icon = Icons.check;
      iconColor = successGreen;
    } else if (_isLoading) {
      title = 'Mengambil lokasi...';
      subtitle = 'Mohon tunggu sebentar';
      icon = Icons.location_searching;
      iconColor = primaryBlue;
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Check Out',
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
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      color: iconColor.withAlpha(35),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 56, color: iconColor),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      color: iconColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Colors.black54,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (today?.checkOutLat != null &&
                      today?.checkOutLng != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Lat: ${today!.checkOutLat!.toStringAsFixed(7)}, Long: ${today.checkOutLng!.toStringAsFixed(7)}',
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
                onPressed: alreadyCheckOut || _isLoading ? null : _doCheckOut,
                icon: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : Icon(alreadyCheckOut ? Icons.check_circle : Icons.logout),
                label: Text(
                  alreadyCheckOut
                      ? 'Sudah Check Out'
                      : _isLoading
                      ? 'Memproses...'
                      : 'Check Out Sekarang',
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

import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AttendanceConfig {
  // Titik target presensi.
  // Ini saya sesuaikan dengan titik lokasi yang muncul di screenshot kamu.
  // Kalau nanti mau pakai titik Gedung TI yang lebih akurat, ubah angka ini.
  static const double targetLat = -8.1576538;
  static const double targetLng = 113.7227295;

  static const String targetName = 'Gedung TI Politeknik Negeri Jember';

  // Radius presensi dalam meter.
  static const double allowedRadiusMeter = 120;

  // Jam masuk sekolah.
  static const int checkInHour = 7;
  static const int checkInMinute = 0;

  // Jam pulang sekolah.
  static const int checkOutHour = 15;
  static const int checkOutMinute = 30;
}

class AttendanceActionResult {
  final bool success;
  final String title;
  final String message;
  final double? distance;
  final Position? position;
  final DateTime? time;

  const AttendanceActionResult({
    required this.success,
    required this.title,
    required this.message,
    this.distance,
    this.position,
    this.time,
  });
}

class AttendanceDayRecord {
  final String dateKey;
  final DateTime date;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final double? checkInLat;
  final double? checkInLng;
  final double? checkOutLat;
  final double? checkOutLng;
  final double? checkInDistance;
  final double? checkOutDistance;
  final String status;

  const AttendanceDayRecord({
    required this.dateKey,
    required this.date,
    this.checkInTime,
    this.checkOutTime,
    this.checkInLat,
    this.checkInLng,
    this.checkOutLat,
    this.checkOutLng,
    this.checkInDistance,
    this.checkOutDistance,
    required this.status,
  });

  bool get hasCheckIn => checkInTime != null;
  bool get hasCheckOut => checkOutTime != null;

  String get statusLabel {
    if (status == 'tidak_hadir') return 'Tidak Hadir';
    if (status == 'terlambat') return 'Terlambat';
    if (hasCheckIn && hasCheckOut) return 'Hadir Penuh';
    if (hasCheckIn) return 'Sudah Check In';
    return 'Belum Presensi';
  }
}

class AttendanceMonthSummary {
  final int hadir;
  final int terlambat;
  final int tidakHadir;

  const AttendanceMonthSummary({
    required this.hadir,
    required this.terlambat,
    required this.tidakHadir,
  });
}

class AttendanceLocalService {
  static const int _demoVersion = 3;

  static String dateKey(DateTime date) {
    final y = date.year.toString();
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String _key(DateTime date, String field) {
    return 'attendance_${dateKey(date)}_$field';
  }

  static DateTime? _parseDate(String? value) {
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  static String formatTime(DateTime? dateTime, {bool withSecond = false}) {
    if (dateTime == null) return '-';

    final h = dateTime.hour.toString().padLeft(2, '0');
    final m = dateTime.minute.toString().padLeft(2, '0');
    final s = dateTime.second.toString().padLeft(2, '0');

    return withSecond ? '$h:$m:$s' : '$h:$m';
  }

  static String monthName(int month) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return months[month - 1];
  }

  static String dayName(int weekday) {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];

    return days[weekday - 1];
  }

  static String fullDate(DateTime date) {
    return '${dayName(date.weekday)}, ${date.day} ${monthName(date.month)} ${date.year}';
  }

  static bool isLateCheckIn(DateTime now) {
    final checkInLimit = DateTime(
      now.year,
      now.month,
      now.day,
      AttendanceConfig.checkInHour,
      AttendanceConfig.checkInMinute,
    );

    return now.isAfter(checkInLimit);
  }

  static bool isAfterCheckOutTime(DateTime now) {
    final checkOutLimit = DateTime(
      now.year,
      now.month,
      now.day,
      AttendanceConfig.checkOutHour,
      AttendanceConfig.checkOutMinute,
    );

    return now.isAtSameMomentAs(checkOutLimit) || now.isAfter(checkOutLimit);
  }

  static double distanceFromTarget(Position position) {
    return Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      AttendanceConfig.targetLat,
      AttendanceConfig.targetLng,
    );
  }

  static Future<Position?> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) return null;

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) return null;
    if (permission == LocationPermission.deniedForever) return null;

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  static Future<void> ensureDemoData() async {
    final prefs = await SharedPreferences.getInstance();
    final currentVersion = prefs.getInt('attendance_demo_version') ?? 0;

    if (currentVersion == _demoVersion) return;

    final now = DateTime.now();

    final demoData = <int, String>{
      1: 'hadir',
      2: 'hadir',
      3: 'terlambat',
      4: 'hadir',
      5: 'tidak_hadir',
      6: 'hadir',
      7: 'terlambat',
    };

    for (final item in demoData.entries) {
      final date = now.subtract(Duration(days: item.key));
      final status = item.value;

      if (status == 'tidak_hadir') {
        await prefs.setString(_key(date, 'status'), 'tidak_hadir');
        continue;
      }

      final checkIn = DateTime(
        date.year,
        date.month,
        date.day,
        status == 'terlambat' ? 7 : 6,
        status == 'terlambat' ? 24 : 55,
      );

      final checkOut = DateTime(date.year, date.month, date.day, 15, 45);

      await prefs.setString(
        _key(date, 'check_in_time'),
        checkIn.toIso8601String(),
      );

      await prefs.setString(
        _key(date, 'check_out_time'),
        checkOut.toIso8601String(),
      );

      await prefs.setDouble(
        _key(date, 'check_in_lat'),
        AttendanceConfig.targetLat,
      );

      await prefs.setDouble(
        _key(date, 'check_in_lng'),
        AttendanceConfig.targetLng,
      );

      await prefs.setDouble(
        _key(date, 'check_out_lat'),
        AttendanceConfig.targetLat,
      );

      await prefs.setDouble(
        _key(date, 'check_out_lng'),
        AttendanceConfig.targetLng,
      );

      await prefs.setDouble(_key(date, 'check_in_distance'), 8.5);
      await prefs.setDouble(_key(date, 'check_out_distance'), 10.2);
      await prefs.setString(_key(date, 'status'), status);
    }

    await prefs.setInt('attendance_demo_version', _demoVersion);
  }

  static Future<AttendanceDayRecord> getRecord(DateTime date) async {
    await ensureDemoData();

    final prefs = await SharedPreferences.getInstance();

    return AttendanceDayRecord(
      dateKey: dateKey(date),
      date: date,
      checkInTime: _parseDate(prefs.getString(_key(date, 'check_in_time'))),
      checkOutTime: _parseDate(prefs.getString(_key(date, 'check_out_time'))),
      checkInLat: prefs.getDouble(_key(date, 'check_in_lat')),
      checkInLng: prefs.getDouble(_key(date, 'check_in_lng')),
      checkOutLat: prefs.getDouble(_key(date, 'check_out_lat')),
      checkOutLng: prefs.getDouble(_key(date, 'check_out_lng')),
      checkInDistance: prefs.getDouble(_key(date, 'check_in_distance')),
      checkOutDistance: prefs.getDouble(_key(date, 'check_out_distance')),
      status: prefs.getString(_key(date, 'status')) ?? '',
    );
  }

  static Future<AttendanceDayRecord> getTodayRecord() {
    return getRecord(DateTime.now());
  }

  static Future<AttendanceActionResult> checkIn(Position position) async {
    final now = DateTime.now();
    final today = await getTodayRecord();

    if (today.hasCheckIn) {
      return const AttendanceActionResult(
        success: false,
        title: 'Sudah Check In',
        message: 'Check In hanya bisa dilakukan satu kali dalam satu hari.',
      );
    }

    final distance = distanceFromTarget(position);

    if (distance > AttendanceConfig.allowedRadiusMeter) {
      return AttendanceActionResult(
        success: false,
        title: 'Di Luar Area',
        message:
            'Jarak kamu ${distance.toStringAsFixed(1)} meter dari titik presensi.',
        distance: distance,
        position: position,
        time: now,
      );
    }

    final status = isLateCheckIn(now) ? 'terlambat' : 'hadir';

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_key(now, 'check_in_time'), now.toIso8601String());
    await prefs.setDouble(_key(now, 'check_in_lat'), position.latitude);
    await prefs.setDouble(_key(now, 'check_in_lng'), position.longitude);
    await prefs.setDouble(_key(now, 'check_in_distance'), distance);
    await prefs.setString(_key(now, 'status'), status);

    return AttendanceActionResult(
      success: true,
      title: status == 'terlambat' ? 'Check In Terlambat' : 'Check In Berhasil',
      message: status == 'terlambat'
          ? 'Kamu Check In setelah jam 07.00 WIB.'
          : 'Presensi masuk berhasil disimpan.',
      distance: distance,
      position: position,
      time: now,
    );
  }

  static Future<AttendanceActionResult> checkOut(Position position) async {
    final now = DateTime.now();
    final today = await getTodayRecord();

    if (!today.hasCheckIn) {
      return const AttendanceActionResult(
        success: false,
        title: 'Belum Check In',
        message: 'Kamu harus Check In terlebih dahulu.',
      );
    }

    if (today.hasCheckOut) {
      return const AttendanceActionResult(
        success: false,
        title: 'Sudah Check Out',
        message: 'Check Out hanya bisa dilakukan satu kali dalam satu hari.',
      );
    }

    if (!isAfterCheckOutTime(now)) {
      return const AttendanceActionResult(
        success: false,
        title: 'Belum Waktu Pulang',
        message: 'Check Out dapat dilakukan setelah 15.30 WIB.',
      );
    }

    final distance = distanceFromTarget(position);

    if (distance > AttendanceConfig.allowedRadiusMeter) {
      return AttendanceActionResult(
        success: false,
        title: 'Di Luar Area',
        message:
            'Jarak kamu ${distance.toStringAsFixed(1)} meter dari titik presensi.',
        distance: distance,
        position: position,
        time: now,
      );
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_key(now, 'check_out_time'), now.toIso8601String());
    await prefs.setDouble(_key(now, 'check_out_lat'), position.latitude);
    await prefs.setDouble(_key(now, 'check_out_lng'), position.longitude);
    await prefs.setDouble(_key(now, 'check_out_distance'), distance);

    return AttendanceActionResult(
      success: true,
      title: 'Check Out Berhasil',
      message: 'Presensi pulang berhasil disimpan.',
      distance: distance,
      position: position,
      time: now,
    );
  }

  static Future<List<AttendanceDayRecord>> getMonthRecords(
    int year,
    int month,
  ) async {
    await ensureDemoData();

    final lastDay = DateTime(year, month + 1, 0).day;
    final records = <AttendanceDayRecord>[];

    for (int day = 1; day <= lastDay; day++) {
      records.add(await getRecord(DateTime(year, month, day)));
    }

    return records;
  }

  static Future<List<AttendanceDayRecord>> getFilledMonthRecords(
    int year,
    int month,
  ) async {
    final records = await getMonthRecords(year, month);

    final filled = records.where((record) {
      return record.hasCheckIn ||
          record.hasCheckOut ||
          record.status == 'tidak_hadir';
    }).toList();

    filled.sort((a, b) => b.date.compareTo(a.date));

    return filled;
  }

  static Future<AttendanceMonthSummary> getMonthSummary(
    int year,
    int month,
  ) async {
    final records = await getMonthRecords(year, month);

    final hadir = records.where((record) {
      return record.status == 'hadir';
    }).length;

    final terlambat = records.where((record) {
      return record.status == 'terlambat';
    }).length;

    final tidakHadir = records.where((record) {
      return record.status == 'tidak_hadir';
    }).length;

    return AttendanceMonthSummary(
      hadir: hadir,
      terlambat: terlambat,
      tidakHadir: tidakHadir,
    );
  }
}

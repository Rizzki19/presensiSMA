import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ProfileLocalData {
  final String name;
  final String nisn;
  final String position;
  final String email;
  final String phone;
  final String password;
  final String role;
  final String? imagePath;

  const ProfileLocalData({
    required this.name,
    required this.nisn,
    required this.position,
    required this.email,
    required this.phone,
    required this.password,
    required this.role,
    this.imagePath,
  });

  ProfileLocalData copyWith({
    String? name,
    String? nisn,
    String? position,
    String? email,
    String? phone,
    String? password,
    String? role,
    String? imagePath,
  }) {
    return ProfileLocalData(
      name: name ?? this.name,
      nisn: nisn ?? this.nisn,
      position: position ?? this.position,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      password: password ?? this.password,
      role: role ?? this.role,
      imagePath: imagePath ?? this.imagePath,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'nisn': nisn,
      'position': position,
      'email': email,
      'phone': phone,
      'password': password,
      'role': role,
      'imagePath': imagePath,
    };
  }

  factory ProfileLocalData.fromMap(Map<String, dynamic> map) {
    return ProfileLocalData(
      name: map['name']?.toString() ?? 'Tamu',
      nisn: map['nisn']?.toString() ?? '',
      position: map['position']?.toString() ?? 'Siswa',
      email: map['email']?.toString() ?? '',
      phone: map['phone']?.toString() ?? '',
      password: map['password']?.toString() ?? '',
      role: map['role']?.toString() ?? 'siswa',
      imagePath: map['imagePath']?.toString(),
    );
  }
}

class ProfileLocalService {
  static const String _usersKey = 'registered_users';
  static const String _currentEmailKey = 'current_user_email';

  static const ProfileLocalData adminDefault = ProfileLocalData(
    name: 'Admin Sekolah',
    nisn: 'ADMIN001',
    position: 'Admin',
    email: 'admin@sekolah.sch.id',
    phone: '0812-0000-0000',
    password: 'admin123',
    role: 'admin',
  );

  static Future<List<ProfileLocalData>> getUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_usersKey);

    if (raw == null || raw.isEmpty) {
      return [adminDefault];
    }

    try {
      final decoded = jsonDecode(raw);

      if (decoded is! List) {
        return [adminDefault];
      }

      final users = decoded
          .whereType<Map>()
          .map(
            (item) => ProfileLocalData.fromMap(Map<String, dynamic>.from(item)),
          )
          .toList();

      final hasAdmin = users.any(
        (user) => user.email.toLowerCase() == adminDefault.email.toLowerCase(),
      );

      if (!hasAdmin) {
        users.insert(0, adminDefault);
      }

      return users;
    } catch (_) {
      return [adminDefault];
    }
  }

  static Future<void> _saveUsers(List<ProfileLocalData> users) async {
    final prefs = await SharedPreferences.getInstance();

    final data = users.map((user) => user.toMap()).toList();

    await prefs.setString(_usersKey, jsonEncode(data));
  }

  static Future<bool> emailExists(String email) async {
    final users = await getUsers();

    return users.any((user) => user.email.toLowerCase() == email.toLowerCase());
  }

  static Future<ProfileLocalData> registerUser({
    required String name,
    required String nisn,
    required String position,
    required String email,
    required String phone,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    final users = await getUsers();

    final exists = users.any((user) => user.email.toLowerCase() == cleanEmail);

    if (exists) {
      throw Exception('Email sudah terdaftar.');
    }

    final newUser = ProfileLocalData(
      name: name.trim(),
      nisn: nisn.trim(),
      position: position.trim().isEmpty ? 'Siswa' : position.trim(),
      email: cleanEmail,
      phone: phone.trim(),
      password: password.trim(),
      role: 'siswa',
    );

    users.add(newUser);

    await _saveUsers(users);
    await setCurrentUser(cleanEmail);

    return newUser;
  }

  static Future<ProfileLocalData?> loginUser({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanPassword = password.trim();

    final users = await getUsers();

    for (final user in users) {
      if (user.email.toLowerCase() == cleanEmail &&
          user.password == cleanPassword) {
        await setCurrentUser(user.email);
        return user;
      }
    }

    return null;
  }

  static Future<void> setCurrentUser(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currentEmailKey, email.trim().toLowerCase());
  }

  static Future<String?> getCurrentEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_currentEmailKey);
  }

  static Future<ProfileLocalData?> getCurrentProfile() async {
    final currentEmail = await getCurrentEmail();

    if (currentEmail == null || currentEmail.isEmpty) {
      return null;
    }

    final users = await getUsers();

    for (final user in users) {
      if (user.email.toLowerCase() == currentEmail.toLowerCase()) {
        return user;
      }
    }

    return null;
  }

  static Future<ProfileLocalData> getProfileOrGuest() async {
    final current = await getCurrentProfile();

    if (current != null) {
      return current;
    }

    return const ProfileLocalData(
      name: 'Tamu',
      nisn: '-',
      position: 'Belum Login',
      email: '-',
      phone: '-',
      password: '',
      role: 'guest',
    );
  }

  static Future<void> saveCurrentProfile({
    required String name,
    required String nisn,
    required String position,
    required String email,
    required String phone,
    required String password,
    String? imagePath,
  }) async {
    final currentEmail = await getCurrentEmail();

    if (currentEmail == null || currentEmail.isEmpty) {
      throw Exception('User belum login.');
    }

    final users = await getUsers();

    final index = users.indexWhere(
      (user) => user.email.toLowerCase() == currentEmail.toLowerCase(),
    );

    if (index == -1) {
      throw Exception('Data user tidak ditemukan.');
    }

    final oldUser = users[index];

    final updatedUser = oldUser.copyWith(
      name: name.trim(),
      nisn: nisn.trim(),
      position: position.trim(),
      email: email.trim().toLowerCase(),
      phone: phone.trim(),
      password: password.trim().isEmpty ? oldUser.password : password.trim(),
      imagePath: imagePath,
    );

    users[index] = updatedUser;

    await _saveUsers(users);
    await setCurrentUser(updatedUser.email);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentEmailKey);
  }
}

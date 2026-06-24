import 'package:presen_app/core/enums/gender.dart';

class Profile {
  final int id;
  final String? imagePath;
  final String name;
  final String position;
  final String email;
  final String password;
  final Gender gender;

  const Profile({
    this.id = 0,
    this.imagePath,
    required this.name,
    required this.position,
    required this.email,
    required this.password,
    required this.gender,
  });
}

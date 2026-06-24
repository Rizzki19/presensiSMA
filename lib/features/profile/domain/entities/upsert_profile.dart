import 'package:presen_app/core/enums/gender.dart';
import 'package:presen_app/features/profile/domain/entities/profile.dart';

class UpsertProfile extends Profile {
  const UpsertProfile({
    required super.id,
    super.imagePath,
    required super.name,
    required super.position,
    required super.email,
    required super.password,
    required super.gender,
  });

  factory UpsertProfile.fromProfile(Profile profile) {
    return UpsertProfile(
      id: profile.id,
      imagePath: profile.imagePath,
      name: profile.name,
      position: profile.position,
      email: profile.email,
      password: profile.password,
      gender: profile.gender,
    );
  }

  UpsertProfile copyWith({
    int? id,
    String? imagePath,
    String? name,
    String? position,
    String? email,
    String? password,
    Gender? gender,
  }) {
    return UpsertProfile(
      id: id ?? this.id,
      imagePath: imagePath ?? this.imagePath,
      name: name ?? this.name,
      position: position ?? this.position,
      email: email ?? this.email,
      password: password ?? this.password,
      gender: gender ?? this.gender,
    );
  }
}

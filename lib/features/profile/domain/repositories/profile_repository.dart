import 'package:presen_app/core/database/app_database.dart';
import 'package:presen_app/features/profile/domain/entities/profile.dart';
import 'package:presen_app/features/profile/domain/entities/upsert_profile.dart';

abstract class IProfileRepository {
  Future<Profile?> getProfile(int id);

  // Dibuat optional agar aman dipanggil fetchProfile() atau fetchProfile(id)
  Future<Profile?> fetchProfile([int id = 1]);

  Future<void> saveProfile(UpsertProfile profile);
}

class ProfileRepositoryImpl implements IProfileRepository {
  final AppDatabase appDatabase;

  ProfileRepositoryImpl(this.appDatabase);

  @override
  Future<Profile?> getProfile(int id) {
    return appDatabase.userDao.getProfile(id);
  }

  @override
  Future<Profile?> fetchProfile([int id = 1]) {
    return getProfile(id);
  }

  @override
  Future<void> saveProfile(UpsertProfile profile) {
    return appDatabase.userDao.saveProfile(profile);
  }
}

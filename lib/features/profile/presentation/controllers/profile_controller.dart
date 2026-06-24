import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:presen_app/features/profile/domain/entities/upsert_profile.dart';
import 'package:presen_app/features/profile/domain/repositories/profile_repository.dart';

class ProfileController extends StateNotifier<AsyncValue<void>> {
  final IProfileRepository _repository;

  ProfileController(this._repository) : super(const AsyncValue.data(null));

  Future<void> saveProfile(UpsertProfile profile) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.saveProfile(profile));
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/features/auth/data/auth_service.dart';
import '../../domain/entities/user_profile.dart';

final userProfileProvider = NotifierProvider<UserProfileNotifier, UserProfile>(
  UserProfileNotifier.new,
);

class UserProfileNotifier extends Notifier<UserProfile> {
  @override
  UserProfile build() {
    final user = ref.watch(authSessionProvider);
    if (user == null) return UserProfile.initial();

    final emailParts = user.email.split('@');
    final username = emailParts.isNotEmpty && emailParts.first.isNotEmpty
        ? emailParts.first
        : 'user';
    final occupation = user.role == 'admin' ? 'Admin' : 'Pengguna';

    return UserProfile.initial().copyWith(
      fullName: user.namaLengkap.isNotEmpty ? user.namaLengkap : username,
      username: username,
      email: user.email,
      occupation: occupation,
    );
  }

  void updateProfile(UserProfile newProfile) {
    state = newProfile;
  }
}


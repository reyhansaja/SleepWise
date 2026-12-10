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

  void setWearableConnected(bool connected) {
    state = state.copyWith(isWearableConnected: connected);
  }

  Future<void> fetchProfile() async {
    final user = ref.read(authSessionProvider);
    if (user == null) throw AuthException('Sesi berakhir, silakan login ulang.');

    final api = ref.read(authApiProvider);
    final profileData = await api.getProfile(user.token);

    // Parse data dari backend
    final birthDateStr = profileData['birth_date'] as String?;
    DateTime? birthDate;
    if (birthDateStr != null && birthDateStr.isNotEmpty) {
      try {
        birthDate = DateTime.parse(birthDateStr);
      } catch (_) {
        birthDate = DateTime.now().subtract(const Duration(days: 365 * 20));
      }
    }

    final fetchedProfile = UserProfile(
      fullName: profileData['nama_lengkap'] as String? ?? user.namaLengkap,
      username: profileData['username'] as String? ?? '',
      email: profileData['email'] as String? ?? user.email,
      birthDate: birthDate ?? DateTime.now().subtract(const Duration(days: 365 * 20)),
      gender: profileData['gender'] as String? ?? 'Laki-laki',
      occupation: profileData['occupation'] as String? ?? 'Mahasiswa',
      avatarId: profileData['avatar_id'] as String? ?? 'default-1',
    );

    state = fetchedProfile;
  }

  Future<void> saveProfile() async {
    final user = ref.read(authSessionProvider);
    if (user == null) throw AuthException('Sesi berakhir, silakan login ulang.');

    final api = ref.read(authApiProvider);
    
    final birthDateStr = "${state.birthDate.year.toString().padLeft(4, '0')}-"
        "${state.birthDate.month.toString().padLeft(2, '0')}-"
        "${state.birthDate.day.toString().padLeft(2, '0')}";

    final updatedData = await api.updateProfile(
      user.token,
      fullName: state.fullName,
      username: state.username,
      birthDate: birthDateStr,
      gender: state.gender,
      occupation: state.occupation,
      avatarId: state.avatarId,
    );

    // Rebuild state dari data yang dikembalikan server (source of truth)
    final updatedProfile = UserProfile(
      fullName: updatedData['nama_lengkap'] as String? ?? state.fullName,
      username: updatedData['username'] as String? ?? state.username,
      email: updatedData['email'] as String? ?? user.email,
      birthDate: state.birthDate,
      gender: updatedData['gender'] as String? ?? state.gender,
      occupation: updatedData['occupation'] as String? ?? state.occupation,
      avatarId: updatedData['avatar_id'] as String? ?? state.avatarId,
    );
    state = updatedProfile;

    // Update local session if needed (e.g., if full name changed)
    if (updatedData['nama_lengkap'] != null) {
      final updatedUser = AuthUser(
        id: user.id,
        namaLengkap: updatedData['nama_lengkap'] as String,
        email: user.email,
        role: user.role,
        token: user.token,
      );
      ref.read(authSessionProvider.notifier).set(updatedUser);
    }
  }
}


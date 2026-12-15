import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/features/auth/data/auth_service.dart';
import '../../domain/entities/user_profile.dart';

final userProfileProvider = NotifierProvider<UserProfileNotifier, UserProfile>(
  UserProfileNotifier.new,
);

class UserProfileNotifier extends Notifier<UserProfile> {
  @override
  UserProfile build() {
    ref.watch(authSessionProvider.select((u) => u?.id));
    final user = ref.read(authSessionProvider);
    if (user == null) return UserProfile.initial();

    final emailParts = user.email.split('@');
    final username = emailParts.isNotEmpty && emailParts.first.isNotEmpty
        ? emailParts.first
        : 'user';
    final occupation = user.role == 'admin' ? 'Admin' : 'Pengguna';

    // Muat profil lengkap (birth_date, avatar_id, gender, occupation, username) dari database
    Future.microtask(() => _loadFromDB());

    return UserProfile.initial().copyWith(
      fullName: user.namaLengkap.isNotEmpty ? user.namaLengkap : username,
      username: username,
      email: user.email,
      occupation: occupation,
    );
  }

  Future<void> _loadFromDB() async {
    try {
      await fetchProfile();
    } catch (_) {}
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

    final serverUsername = (profileData['username'] as String? ?? '').trim();
    final serverGender = (profileData['gender'] as String? ?? '').trim();
    final serverOccupation = (profileData['occupation'] as String? ?? '').trim();
    final serverAvatarId = (profileData['avatar_id'] as String? ?? '').trim();

    final fetchedProfile = UserProfile(
      fullName: profileData['nama_lengkap'] as String? ?? user.namaLengkap,
      username: serverUsername.isNotEmpty ? serverUsername : state.username,
      email: profileData['email'] as String? ?? user.email,
      birthDate: birthDate ?? state.birthDate,
      gender: serverGender.isNotEmpty ? serverGender : state.gender,
      occupation: serverOccupation.isNotEmpty ? serverOccupation : state.occupation,
      avatarId: serverAvatarId.isNotEmpty ? serverAvatarId : state.avatarId,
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
      email: state.email,
      birthDate: birthDateStr,
      gender: state.gender,
      occupation: state.occupation,
      avatarId: state.avatarId,
    );

    final updatedBirthDateStr = updatedData['birth_date'] as String?;
    DateTime resolvedBirthDate = state.birthDate;
    if (updatedBirthDateStr != null && updatedBirthDateStr.isNotEmpty) {
      resolvedBirthDate =
          DateTime.tryParse(updatedBirthDateStr) ?? state.birthDate;
    }

    // Rebuild state dari data yang dikembalikan server (source of truth)
    final updatedProfile = UserProfile(
      fullName: updatedData['nama_lengkap'] as String? ?? state.fullName,
      username: updatedData['username'] as String? ?? state.username,
      email: updatedData['email'] as String? ?? state.email,
      birthDate: resolvedBirthDate,
      gender: updatedData['gender'] as String? ?? state.gender,
      occupation: updatedData['occupation'] as String? ?? state.occupation,
      avatarId: updatedData['avatar_id'] as String? ?? state.avatarId,
    );
    state = updatedProfile;

    // Update local session if needed (full name or email changed)
    final newFullName = updatedData['nama_lengkap'] as String? ?? user.namaLengkap;
    final newEmail = updatedData['email'] as String? ?? user.email;
    if (newFullName != user.namaLengkap || newEmail != user.email) {
      final updatedUser = AuthUser(
        id: user.id,
        namaLengkap: newFullName,
        email: newEmail,
        role: user.role,
        token: user.token,
      );
      ref.read(authSessionProvider.notifier).set(updatedUser);
    }
  }
}


import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../auth/data/auth_service.dart';
import '../../domain/entities/onboarding_step.dart';

class OnboardingState {
  final Set<String> completedIds;
  final bool isDismissed;

  const OnboardingState({
    this.completedIds = const {},
    this.isDismissed = false,
  });

  int get totalSteps => kSleepWiseOnboardingSteps.length;
  int get completedCount => completedIds.length;
  double get progress =>
      totalSteps == 0 ? 0.0 : (completedCount / totalSteps).clamp(0.0, 1.0);
  bool get isAllCompleted => completedCount >= totalSteps;

  bool isStepCompleted(String id) => completedIds.contains(id);

  Map<String, dynamic> toJson() => {
        'completedIds': completedIds.toList(),
        'isDismissed': isDismissed,
      };

  factory OnboardingState.fromJson(Map<String, dynamic> json) {
    final ids = (json['completedIds'] as List?)
            ?.map((e) => e.toString())
            .toSet() ??
        const <String>{};
    return OnboardingState(
      completedIds: ids,
      isDismissed: json['isDismissed'] as bool? ?? false,
    );
  }

  OnboardingState copyWith({
    Set<String>? completedIds,
    bool? isDismissed,
  }) {
    return OnboardingState(
      completedIds: completedIds ?? this.completedIds,
      isDismissed: isDismissed ?? this.isDismissed,
    );
  }
}

/// Di-override di `main.dart` agar progress terbaca sinkron saat startup.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

final onboardingProvider =
    NotifierProvider<OnboardingNotifier, OnboardingState>(
  OnboardingNotifier.new,
);

class OnboardingNotifier extends Notifier<OnboardingState> {
  static String storageKeyFor(AuthUser? user) {
    if (user == null || user.email.trim().isEmpty) {
      return 'sleepwise_onboarding_guest';
    }
    return 'sleepwise_onboarding_${user.id}_${user.email.trim().toLowerCase()}';
  }

  String get _currentKey => storageKeyFor(ref.read(authSessionProvider));

  @override
  OnboardingState build() {
    final user = ref.watch(authSessionProvider);
    final prefs = ref.watch(sharedPreferencesProvider);
    final key = storageKeyFor(user);

    if (prefs != null) {
      return _readFromPrefs(prefs, key);
    }

    _loadAsync(key);
    return const OnboardingState();
  }

  OnboardingState _readFromPrefs(SharedPreferences prefs, String key) {
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return const OnboardingState();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return OnboardingState.fromJson(decoded);
      }
    } catch (_) {
      // Abaikan data korup dan mulai dengan state default.
    }
    return const OnboardingState();
  }

  Future<void> _loadAsync(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final loaded = _readFromPrefs(prefs, key);
      if (_currentKey == key &&
          (loaded.completedIds.isNotEmpty || loaded.isDismissed)) {
        state = loaded;
      }
    } catch (_) {
      // Abaikan jika SharedPreferences tidak tersedia di lingkungan test tertentu.
    }
  }

  Future<void> _persist(String key, OnboardingState nextState) async {
    try {
      final prefs =
          ref.read(sharedPreferencesProvider) ?? await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(nextState.toJson()));
    } catch (_) {
      // Abaikan jika penyimpanan gagal di lingkungan test.
    }
  }

  void completeStep(String stepId) {
    if (state.completedIds.contains(stepId)) return;
    final next = state.copyWith(
      completedIds: {...state.completedIds, stepId},
    );
    state = next;
    _persist(_currentKey, next);
  }

  void toggleStep(String stepId) {
    final nextIds = {...state.completedIds};
    if (nextIds.contains(stepId)) {
      nextIds.remove(stepId);
    } else {
      nextIds.add(stepId);
    }
    final next = state.copyWith(completedIds: nextIds);
    state = next;
    _persist(_currentKey, next);
  }

  void dismissGuide() {
    if (state.isDismissed) return;
    final next = state.copyWith(isDismissed: true);
    state = next;
    _persist(_currentKey, next);
  }

  void showGuide() {
    if (!state.isDismissed) return;
    final next = state.copyWith(isDismissed: false);
    state = next;
    _persist(_currentKey, next);
  }

  void resetGuide() {
    const next = OnboardingState();
    state = next;
    _persist(_currentKey, next);
  }
}

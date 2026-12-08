import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/onboarding/presentation/providers/onboarding_provider.dart';

final themeModeProvider = NotifierProvider<ThemeModeNotifier, bool>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  void toggle() {
    state = !state;
    ref.read(onboardingProvider.notifier).completeStep('circadian_target');
  }
}

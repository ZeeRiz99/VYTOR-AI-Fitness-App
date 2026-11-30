import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'onboarding_status.g.dart';

/// Whether onboarding was completed, read from Drift before the first frame
/// (bootstrap override), so the router never flashes the wrong screen.
@Riverpod(keepAlive: true)
bool initialOnboarded(Ref ref) => false;

/// Drives the router's onboarding guard.
@Riverpod(keepAlive: true)
class OnboardingStatus extends _$OnboardingStatus {
  @override
  bool build() => ref.watch(initialOnboardedProvider);

  /// Called after the profile is saved and the user leaves the summary.
  void markComplete() => state = true;
}

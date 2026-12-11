import '../repositories/onboarding_repository.dart';

class IsOnboardingCompleted {
  const IsOnboardingCompleted(this._repository);

  final OnboardingRepository _repository;

  bool call() => _repository.isCompleted();
}

class CompleteOnboarding {
  const CompleteOnboarding(this._repository);

  final OnboardingRepository _repository;

  Future<void> call() => _repository.markCompleted();
}

import 'package:equatable/equatable.dart';

/// Versioning constants governing AI assistant Terms & Accuracy acceptance.
class AiPolicyConstants {
  const AiPolicyConstants._();

  /// Increment whenever terms, privacy disclosures, or disclaimers change meaningfully.
  static const String currentPolicyVersion = '1.0';
}

/// Persisted consent state for the local AI assistant policy.
class AiPolicyConsentStatus extends Equatable {
  const AiPolicyConsentStatus({
    required this.hasAcceptedCurrentVersion,
    required this.currentPolicyVersion,
    this.acceptedVersion,
    this.acceptedAt,
  });

  final bool hasAcceptedCurrentVersion;
  final String currentPolicyVersion;
  final String? acceptedVersion;
  final DateTime? acceptedAt;

  @override
  List<Object?> get props => [
    hasAcceptedCurrentVersion,
    currentPolicyVersion,
    acceptedVersion,
    acceptedAt,
  ];
}

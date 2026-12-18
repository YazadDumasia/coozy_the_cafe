import 'package:coozy_the_cafe/packages/auth/data/services/security_storage_service.dart';

/// Outcome of validating a one-time passcode against an issued challenge.
enum OtpVerificationOutcome {
  verified,
  emptyInput,
  noActiveChallenge,
  expired,
  tooManyAttempts,
  invalidCode,
}

/// Stateful, single-use OTP verifier enforcing expiry, attempt limits, and
/// constant-time comparison.
class OtpChallengeVerifier {
  OtpChallengeVerifier({
    this.ttl = const Duration(minutes: 5),
    this.maxAttempts = 5,
    String? initialOtp,
    DateTime? issuedAt,
  }) {
    if (initialOtp != null && initialOtp.isNotEmpty) {
      issueNewChallenge(initialOtp, now: issuedAt);
    }
  }

  final Duration ttl;
  final int maxAttempts;

  String? _expectedOtp;
  DateTime? _expiresAt;
  int _failedAttempts = 0;
  bool _consumed = false;

  bool get hasActiveChallenge =>
      !_consumed &&
      _expectedOtp != null &&
      _expectedOtp!.isNotEmpty &&
      _expiresAt != null;

  int get failedAttempts => _failedAttempts;

  void issueNewChallenge(String otp, {DateTime? now}) {
    final trimmed = otp.trim();
    if (trimmed.isEmpty) {
      invalidate();
      return;
    }
    final issuedAt = now ?? DateTime.now();
    _expectedOtp = trimmed;
    _expiresAt = issuedAt.add(ttl);
    _failedAttempts = 0;
    _consumed = false;
  }

  void invalidate() {
    _expectedOtp = null;
    _expiresAt = null;
    _consumed = true;
  }

  OtpVerificationOutcome verify(String enteredOtp, {DateTime? now}) {
    final candidate = enteredOtp.trim();
    if (candidate.isEmpty) {
      return OtpVerificationOutcome.emptyInput;
    }
    if (!hasActiveChallenge) {
      return OtpVerificationOutcome.noActiveChallenge;
    }
    final currentTime = now ?? DateTime.now();
    if (currentTime.isAfter(_expiresAt!)) {
      invalidate();
      return OtpVerificationOutcome.expired;
    }
    if (_failedAttempts >= maxAttempts) {
      invalidate();
      return OtpVerificationOutcome.tooManyAttempts;
    }

    final expected = _expectedOtp!;
    final matched = SecurityStorageService.constantTimeStringEquals(
      candidate,
      expected,
    );
    if (matched) {
      invalidate();
      return OtpVerificationOutcome.verified;
    }

    _failedAttempts++;
    if (_failedAttempts >= maxAttempts) {
      invalidate();
      return OtpVerificationOutcome.tooManyAttempts;
    }
    return OtpVerificationOutcome.invalidCode;
  }
}

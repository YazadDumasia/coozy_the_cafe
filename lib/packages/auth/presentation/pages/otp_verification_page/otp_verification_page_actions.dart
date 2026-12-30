import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:coozy_the_cafe/packages/auth/domain/services/otp_challenge_verifier.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/core/navigation/app_routes.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

class OtpVerificationPageActions {
  static void handleBackPress(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutePath.loginRoute);
    }
  }

  static Future<void> handleVerify({
    required BuildContext context,
    required String currentText,
    required String? expectedOtpNumber,
    OtpChallengeVerifier? verifier,
    TextEditingController? pinController,
    bool? isForgetPassword,
    String? email,
  }) async {
    final trimmedInput = currentText.trim();
    if (trimmedInput.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter the 4-digit verification code.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final activeVerifier =
        verifier ?? OtpChallengeVerifier(initialOtp: expectedOtpNumber);
    final outcome = activeVerifier.verify(trimmedInput);

    if (outcome == OtpVerificationOutcome.verified) {
      core.PlatformUtils.debugLog(
        OtpVerificationPageActions,
        'OTP verified successfully.',
      );

      if (isForgetPassword != true) {
        await shared.LocalManager.instance.setBoolValue(
          key: shared.PreferencesKeys.isLoggedIn,
          value: true,
        );
        // Assign least-privilege role for phone OTP sessions when no role exists
        final existingRole = shared.LocalManager.instance.getLocaleKeys(
          key: shared.PreferencesKeys.userRole,
        );
        if (existingRole == null || existingRole.isEmpty) {
          await shared.LocalManager.instance.setLocaleKeys(
            key: shared.PreferencesKeys.userRole,
            value: 'staff',
          );
        }
        await shared.LocalManager.instance.setBoolValue(
          key: shared.PreferencesKeys.isSuperUser,
          value: false,
        );
      }

      if (context.mounted) {
        if (isForgetPassword == true) {
          final encodedEmail = Uri.encodeComponent(email ?? '');
          context.go(
            '${AppRoutePath.resetPasswordRoute}?email=$encodedEmail',
            extra: {'email': email ?? ''},
          );
        } else {
          context.go(
            AppRoutePath.successfullyScreenRoute,
            extra: {'redirectPath': AppRoutePath.homeRoute},
          );
        }
      }
    } else {
      core.PlatformUtils.debugLog(
        OtpVerificationPageActions,
        'OTP verification failed (${outcome.name}).',
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Incorrect or expired verification code. Please try again.',
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  static String generateNewOtp() {
    return (math.Random.secure().nextInt(9000) + 1000).toString();
  }

  static Future<void> sendOtpMessage({
    required BuildContext context,
    required String? phoneNumber,
    required String? appSignature,
    required String newOtpNumber,
  }) async {
    if (core.PlatformUtils.isMobileApp() == true) {
      core.PlatformUtils.debugLog(
        OtpVerificationPageActions,
        'OTP challenge dispatched to mobile flow.',
      );
    } else {
      core.PlatformUtils.debugLog(
        OtpVerificationPageActions,
        'OTP challenge dispatched to web/desktop flow.',
      );

      if (kDebugMode && context.mounted) {
        shared.DialogUtils.showAutoDismissDialog(
          showDuration: const Duration(seconds: 4),
          context: context,
          title:
              context.tr(
                shared.LocaleKeys.commonInfo,
                track: shared.TrackConstants.commonTrack,
              ) ??
              'Info',
          descriptions:
              context.tr(
                shared.LocaleKeys.webOtpMsg,
                params: {'otpCode': newOtpNumber},
                track: shared.TrackConstants.commonTrack,
              ) ??
              'Web OTP: $newOtpNumber',
          titleIcon: const Icon(
            Icons.info_outline,
            color: Colors.blue,
            size: 48,
          ),
        );
      }
    }
  }

  static String loadSmsSendParams(String? phoneNumber, String? messageBody) {
    final Map<String, dynamic> map = <String, dynamic>{
      'PhoneTo': phoneNumber.toString(),
      'smsMessage': messageBody.toString(),
    };
    return json.encode(map);
  }
}

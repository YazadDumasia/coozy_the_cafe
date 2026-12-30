import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:coozy_the_cafe/packages/shared/gen/assets.gen.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:flutter/services.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as share;
import 'package:coozy_the_cafe/packages/auth/presentation/pages/login_page/cubit/login_screen_cubit.dart';

/// Navigation and event handlers for the user login page.
class LoginPageActions {
  /// Confirms application exit when user initiates a back navigation from login root.
  static Future<void> handlePopAction(
    BuildContext context,
    bool didPop,
    bool isCurrent,
  ) async {
    if (didPop) return;
    if (!isCurrent) return;

    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          context.tr(
                share.LocaleKeys.commonExit,
                track: share.TrackConstants.commonTrack,
              ) ??
              'Exit',
        ),
        content: Text(
          context.tr(
                share.LocaleKeys.commonDoYouWantToGoBack,
                track: share.TrackConstants.commonTrack,
              ) ??
              'Do you want to go back?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              context.tr(
                    share.LocaleKeys.commonNo,
                    track: share.TrackConstants.commonTrack,
                  ) ??
                  'No',
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              context.tr(
                    share.LocaleKeys.commonYes,
                    track: share.TrackConstants.commonTrack,
                  ) ??
                  'Yes',
            ),
          ),
        ],
      ),
    );

    if (shouldExit == true && context.mounted) {
      await SystemChannels.platform.invokeMethod('SystemNavigator.pop');
    }
  }

  /// Validates form inputs and executes the authentication workflow via [LoginScreenCubit].
  static Future<void> callLoginApi(
    BuildContext context,
    GlobalKey<FormState> formKey,
    TextEditingController? emailTextEditingController,
    TextEditingController? passwordTextEditingController,
  ) async {
    if (formKey.currentState?.validate() ?? false) {
      final email = emailTextEditingController?.text ?? '';
      final password = passwordTextEditingController?.text ?? '';
      await context.read<LoginScreenCubit>().submitLogin(
        email: email,
        password: password,
        onSuccess: () {
          if (context.mounted) {
            context.navigateToHome();
          }
        },
        onError: (error) {
          core.PlatformUtils.debugLog(
            LoginPageActions,
            'submitLogin:onError: $error',
          );
          if (context.mounted) {
            share.DialogUtils.showAutoDismissDialog(
              context: context,
              title:
                  context.tr(
                    share.LocaleKeys.commonError,
                    track: share.TrackConstants.commonTrack,
                  ) ??
                  'Error',
              descriptions: error.isNotEmpty
                  ? error
                  : (context.tr(
                          share.LocaleKeys.commonErrorMsg,
                          track: share.TrackConstants.commonTrack,
                        ) ??
                        'Something when wrong. Please try again.'),
              titleIcon: Lottie.asset(
                MediaQuery.of(context).platformBrightness == Brightness.light
                    ? Assets.lottie.errorLightLoaderIcon
                    : Assets.lottie.errorDarkLoaderIcon,
                repeat: false,
              ),
            );
          }
        },
      );
    }
  }

  /// Navigates to the account registration screen.
  static void onGoToRegisterPage(BuildContext context) {
    context.go(core.AppRoutePath.registrationRoute);
  }

  /// Populates the login form with the default superuser test credentials.
  static void fillDefaultTestCredentials(
    BuildContext context,
    GlobalKey<FormState> formKey,
    TextEditingController? emailTextEditingController,
    TextEditingController? passwordTextEditingController,
  ) {
    emailTextEditingController?.text = LoginScreenCubit.defaultTestEmail;
    passwordTextEditingController?.text = LoginScreenCubit.defaultTestPassword;
    final loginCubit = context.read<LoginScreenCubit>();
    loginCubit.updateUserName(LoginScreenCubit.defaultTestEmail);
    loginCubit.updatePassword(LoginScreenCubit.defaultTestPassword);
    formKey.currentState?.validate();
  }
}

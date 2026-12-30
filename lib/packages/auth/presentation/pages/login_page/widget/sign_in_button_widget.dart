import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import 'package:coozy_the_cafe/packages/auth/presentation/pages/login_page/cubit/login_screen_cubit.dart';

class SignInButtonWidget extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final Future<void> Function() callLoginApi;
  const SignInButtonWidget({
    super.key,
    required this.formKey,
    required this.callLoginApi,
  });

  @override
  State<SignInButtonWidget> createState() => _SignInButtonWidgetState();
}

class _SignInButtonWidgetState extends State<SignInButtonWidget> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: context.watch<LoginScreenCubit>().buttonLoadingStream,
      builder: (context, snapshot) {
        final isLoading = snapshot.data == true;
        return Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () async {
                          final cubit = context.read<LoginScreenCubit>();
                          cubit.updateButtonLoading(true);
                          try {
                            if (widget.formKey.currentState?.validate() ??
                                false) {
                              widget.formKey.currentState?.save();
                              await widget.callLoginApi();
                            } else {
                              await shared.LocalManager.instance.setBoolValue(
                                key: shared.PreferencesKeys.isLoggedIn,
                                value: false,
                              );
                            }
                          } finally {
                            if (context.mounted) {
                              cubit.updateButtonLoading(false);
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: Theme.of(context).textTheme.titleLarge!.copyWith(
                      fontWeight: FontWeight.w700,
                      fontStyle: FontStyle.normal,
                    ),
                  ),
                  child: (snapshot.data == null || snapshot.data == false)
                      ? Text(
                          context.tr(
                                shared.LocaleKeys.loginInactiveBtn,
                                track: shared.TrackConstants.loginPageTrack,
                              ) ??
                              'Login',
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator.adaptive(
                                strokeWidth: 3,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                            SizedBox(width: 10),
                            Text(
                              context.tr(
                                    shared.LocaleKeys.loginLoadingInactiveBtn,
                                    track: shared.TrackConstants.loginPageTrack,
                                  ) ??
                                  'Please Wait...',
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

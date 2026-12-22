import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/active_task/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/auth/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/focus/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/habits/widgets/flame_hero.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/support/settings/viewmodel/cubit.dart';
import 'package:unbroken_mobile/router/routes.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/core/screen/screen.dart';

part 'listeners/_login_listener.dart';
part 'widgets/_error_banner.dart';
part 'widgets/_headline.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return const _Body();
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    App.init(context);

    return Screen(
      belowBuilders: const [_LoginListener()],
      child: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.c.screenGradient,
        ),
        child: SafeArea(
          child: BlocBuilder<AuthCubit, AuthState>(
            builder: (context, state) {
              final isSigningIn = state.login.isLoading;
              final errorMessage =
                  state.login.isFailed ? state.login.errorMessage : null;

              return Center(
                child: SingleChildScrollView(
                  padding: Space.h.t24,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const FlameHero(size: 80),
                      Space.y.t24,
                      const _Headline(),
                      Space.y.t16,
                      Text(
                        'Sign in with Google to keep your habits, Today\'s 3, and streaks synchronized across your devices. Once signed in, Unbroken runs offline anytime.',
                        style: AppText.b1.cl(AppTheme.c.subText),
                        textAlign: TextAlign.center,
                      ),
                      if (errorMessage != null) ...[
                        Space.y.t16,
                        _ErrorBanner(message: errorMessage),
                      ],
                      Space.y.t32,
                      AppButton(
                        label: isSigningIn
                            ? 'Signing in with Google…'
                            : 'Continue with Google',
                        style: .primary,
                        size: .large,
                        mainAxisSize: MainAxisSize.max,
                        state: isSigningIn ? .disabled : .def,
                        onTap: isSigningIn
                            ? null
                            : () => AuthCubit.c(context).signInWithGoogle(),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

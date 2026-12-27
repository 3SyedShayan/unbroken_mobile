part of '../login.dart';

class _LoginListener extends StatelessWidget {
  const _LoginListener();

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (prev, curr) =>
          prev.login.action != curr.login.action || prev.user != curr.user,
      listener: (context, state) async {
        if (state.login.isSuccess && state.user != null) {
          final docId = state.user!.firestoreDocumentId ?? state.user!.uid;
          final settingsFuture = SettingsCubit.c(context).startObserving(docId);
          HabitsCubit.c(context).startObserving(docId);
          FocusCubit.c(context).startObserving(docId);
          TasksCubit.c(context).startObserving(docId);
          unawaited(ActiveTaskCubit.maybeOf(context)?.startObserving(docId));
          await settingsFuture;

          if (!context.mounted) return;
          final settings = SettingsCubit.c(context).state.settings;
          if (!settings.hasOnboarded) {
            AppRoutes.onboarding.pushReplace(context);
          } else {
            AppRoutes.home.pushReplace(context);
          }
        }
      },
      child: const SizedBox.shrink(),
    );
  }
}

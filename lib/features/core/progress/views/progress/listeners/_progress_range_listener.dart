part of '../progress.dart';

class _ProgressRangeListener extends StatelessWidget {
  const _ProgressRangeListener();

  @override
  Widget build(BuildContext context) {
    return BlocListener<SettingsCubit, SettingsState>(
      listenWhen: (prev, curr) =>
          prev.settings.progressRange != curr.settings.progressRange,
      listener: (context, state) {
        _ScreenState.s(context).ensureWindows(
          context,
          ProgressRange.fromKey(state.settings.progressRange),
        );
      },
      child: const SizedBox.shrink(),
    );
  }
}

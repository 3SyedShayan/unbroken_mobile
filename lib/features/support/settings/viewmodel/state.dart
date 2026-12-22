part of 'cubit.dart';

class SettingsState extends Equatable {
  final DaySettings settings;
  final String currentDayKey;
  final BlocState<DaySettings> fetch;
  final BlocState<void> update;

  const SettingsState({
    required this.settings,
    required this.currentDayKey,
    required this.fetch,
    required this.update,
  });

  SettingsState.def({DateTime? now})
      : settings = const DaySettings(),
        currentDayKey = const DaySettings().logicalDayKey(now ?? DateTime.now()),
        fetch = BlocState<DaySettings>(),
        update = BlocState<void>();

  SettingsState copyWith({
    DaySettings? settings,
    String? currentDayKey,
    BlocState<DaySettings>? fetch,
    BlocState<void>? update,
  }) {
    return SettingsState(
      settings: settings ?? this.settings,
      currentDayKey: currentDayKey ?? this.currentDayKey,
      fetch: fetch ?? this.fetch,
      update: update ?? this.update,
    );
  }

  @override
  List<Object?> get props => [settings, currentDayKey, fetch, update];
}


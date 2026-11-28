part of 'onboarding.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  final PageController pageController = PageController();
  int _currentPage = 0;
  int get currentPage => _currentPage;

  void onPageChanged(int page) {
    _currentPage = page;
    notifyListeners();
  }

  void nextPage() {
    if (_currentPage < 3) {
      pageController.nextPage(
        duration: AppProps.medium,
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void pickStarterHabit(
    BuildContext context, {
    required String name,
    required String emoji,
    required String colorHex,
  }) {
    HabitsCubit.c(context).createHabit(
      name: name,
      emoji: emoji,
      colorHex: colorHex,
    );
    nextPage();
  }

  Future<void> openHabitForm(BuildContext context) async {
    await Navigator.pushNamed(context, AppRoutes.habitForm);
    if (context.mounted) {
      nextPage();
    }
  }

  Future<void> finishOnboarding(
    BuildContext context, {
    bool enableReminders = false,
  }) async {
    final user = AuthCubit.c(context).state.user;
    final docId = user?.firestoreDocumentId ?? user?.uid;
    await SettingsCubit.c(context).completeOnboarding(
      enableReminders: enableReminders,
      uid: docId,
    );
    if (!context.mounted) return;
    AppRoutes.home.pushReplace(context);
  }

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }
}

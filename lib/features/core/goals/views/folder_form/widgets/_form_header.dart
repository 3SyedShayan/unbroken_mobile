part of '../folder_form.dart';

class _FormHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;

  const _FormHeader({required this.title, required this.onBack});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Padding(
      padding: Space.sym(20, 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: onBack,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: Space.a.t04,
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 20,
                color: AppTheme.c.text,
              ),
            ),
          ),
          Space.x.t12,
          Text(title, style: AppText.h2b.cl(AppTheme.c.text)),
        ],
      ),
    );
  }
}

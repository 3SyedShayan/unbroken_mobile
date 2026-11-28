part of '../form.dart';

class _FormHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;

  const _FormHeader({required this.title, required this.onBack});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Padding(
      padding: Space.sym(16, 12),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            color: AppTheme.c.text,
          ),
          Space.x.t08,
          Text(title, style: AppText.h2b.cl(AppTheme.c.text)),
        ],
      ),
    );
  }
}

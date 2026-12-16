import 'package:flutter/material.dart';

class MindPlanPageHeader extends StatelessWidget
    implements PreferredSizeWidget {
  const MindPlanPageHeader({
    super.key,
    required this.title,
    this.actions = const [],
    this.onBack,
    this.centerTitle = true,
  });

  final String title;
  final List<Widget> actions;
  final VoidCallback? onBack;
  final bool centerTitle;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppBar(
      automaticallyImplyLeading: false,
      centerTitle: centerTitle,
      backgroundColor: Colors.transparent,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      leadingWidth: 58,
      leading: Padding(
        padding: const EdgeInsets.only(left: 10),
        child: Center(
          child: Material(
            color: scheme.surfaceContainerHighest.withValues(alpha: .7),
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'Kembali',
              onPressed: onBack ?? () => Navigator.maybePop(context),
              icon: const Icon(Icons.chevron_left_rounded),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ),
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(
          context,
        ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      actions: [
        for (final action in actions)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Material(
              color: scheme.surfaceContainerHighest.withValues(alpha: .7),
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(width: 48, height: 48, child: action),
            ),
          ),
      ],
    );
  }
}

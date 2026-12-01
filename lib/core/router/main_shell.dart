import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';
import '../constants/app_strings.dart';
import '../widgets/account_avatar.dart';
import '../widgets/eventhub_logo.dart';

class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _tabs = [
    (Icons.explore_outlined, AppStrings.explore, AppStrings.explore),
    (
      Icons.confirmation_number_outlined,
      AppStrings.registered,
      AppStrings.registered,
    ),
    (Icons.event_note_outlined, AppStrings.manage, AppStrings.manageEvents),
    (Icons.person_outline, AppStrings.profile, AppStrings.profile),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final avatarUrl = ref.watch(
      authProvider.select((state) => state.user?.avatarUrl),
    );
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            EventHubLogo(size: 26),
            SizedBox(width: 10),
            Flexible(
              child: Text(AppStrings.appName, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: AppStrings.profile,
              onPressed: () => navigationShell.goBranch(3),
              icon: AccountAvatar(url: avatarUrl, diameter: 34),
            ),
          ),
        ],
      ),
      body: navigationShell,
      bottomNavigationBar: Material(
        color: colors.surface,
        child: SafeArea(
          top: false,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.outlineVariant)),
            ),
            child: Row(
              children: [
                // Nút giữa là thao tác riêng. Chỉ bốn tab có chỉ số trong router.
                for (var index = 0; index < _tabs.length; index++) ...[
                  if (index == 2) const _CreateButton(),
                  Expanded(
                    child: _TabButton(
                      tab: _tabs[index],
                      selected: navigationShell.currentIndex == index,
                      onTap: () => navigationShell.goBranch(index),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CreateButton extends StatelessWidget {
  const _CreateButton();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: AppStrings.createEvent,
      child: SizedBox(
        width: 52,
        height: 48,
        child: FilledButton(
          onPressed: null,
          style: FilledButton.styleFrom(
            padding: EdgeInsets.zero,
            disabledBackgroundColor: colors.primary,
            disabledForegroundColor: colors.onPrimary,
          ),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final (IconData, String, String) tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final foreground = selected ? colors.primary : colors.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: tab.$3,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: selected
                        ? colors.secondaryContainer
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 2,
                    ),
                    child: Icon(tab.$1, color: foreground, size: 22),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tab.$2,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/profile_strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/account_avatar.dart';
import '../../../../core/widgets/read_error_view.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isSigningOut = false;

  Future<void> _confirmSignOut() async {
    if (_isSigningOut) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.confirmLogOutTitle),
        content: const Text(AppStrings.confirmLogOutMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(AppStrings.logOut),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted || _isSigningOut) return;
    setState(() => _isSigningOut = true);
    try {
      await ref.read(authProvider.notifier).logout();
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final user = auth.user;
    if (user == null) {
      return Center(
        child: switch (auth.status) {
          AuthStatus.checking => const CircularProgressIndicator(
            semanticsLabel: ProfileStrings.loading,
          ),
          AuthStatus.unavailable => ReadErrorView(
            error: NetworkException(
              message: auth.message ?? AppStrings.authError,
            ),
            onRetry: () => ref.read(authProvider.notifier).restoreSession(),
          ),
          _ => const Text(ProfileStrings.signInToView),
        },
      );
    }

    final theme = Theme.of(context);
    final address = user.address?.trim();

    return SafeArea(
      top: false,
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  AccountAvatar(url: user.avatarUrl, diameter: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.fullName, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(user.email, style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(AppStrings.profileAddress, style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Text(
            address == null || address.isEmpty ? AppStrings.noAddress : address,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _isSigningOut
                ? null
                : () => context.push('/profile/edit'),
            icon: const Icon(Icons.edit_outlined),
            label: const Text(ProfileStrings.edit),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _isSigningOut ? null : _confirmSignOut,
            icon: _isSigningOut
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.logout),
            label: const Text(AppStrings.logOut),
          ),
        ],
      ),
    );
  }
}

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';

class AccountAvatar extends ConsumerWidget {
  const AccountAvatar({super.key, this.url, required this.diameter});

  final String? url;
  final double diameter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final imageUrl = ref.watch(appConfigProvider).imageUrl(url);
    final colors = Theme.of(context).colorScheme;
    final fallback = ColoredBox(
      color: colors.secondaryContainer,
      child: Icon(
        Icons.person_outline,
        size: diameter * .54,
        color: colors.onSecondaryContainer,
      ),
    );

    return SizedBox.square(
      dimension: diameter,
      child: ClipOval(
        child: imageUrl == null
            ? fallback
            : CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                placeholder: (_, _) => fallback,
                errorWidget: (_, _, _) => fallback,
              ),
      ),
    );
  }
}

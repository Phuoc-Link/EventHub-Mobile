import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import 'eventhub_logo.dart';

class EventCover extends ConsumerWidget {
  const EventCover({
    super.key,
    required this.url,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
  });

  final String? url;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final imageUrl = ref.watch(appConfigProvider).imageUrl(url);
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.primaryContainer,
            Color.alphaBlend(
              colors.primary.withValues(alpha: .22),
              colors.primaryContainer,
            ),
          ],
        ),
      ),
      child: const Center(child: EventHubLogo(size: 48)),
    );

    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ClipRRect(
        borderRadius: borderRadius,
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

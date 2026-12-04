import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/place_search_strings.dart';
import '../../data/models/place_suggestion.dart';
import '../providers/place_search_provider.dart';

class PlaceSearchSheet extends ConsumerStatefulWidget {
  const PlaceSearchSheet({super.key});

  @override
  ConsumerState<PlaceSearchSheet> createState() => _PlaceSearchSheetState();
}

class _PlaceSearchSheetState extends ConsumerState<PlaceSearchSheet> {
  final _search = placeSearchProvider(Object());

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_search);
    final controller = ref.read(_search.notifier);
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: FractionallySizedBox(
        heightFactor: 0.88,
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      PlaceSearchStrings.find,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .closeButtonTooltip,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              TextField(
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  labelText: PlaceSearchStrings.query,
                ),
                onChanged: controller.changeQuery,
              ),
              const SizedBox(height: 12),
              if (state.retryAfterSeconds > 0)
                Text(AppStrings.retryAfter(state.retryAfterSeconds))
              else if (!state.canSearch)
                const Text(PlaceSearchStrings.queryLength)
              else
                switch (state.result) {
                  AsyncLoading() => const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: PlaceSearchStrings.loading,
                    ),
                  ),
                  AsyncData(value: final matches) =>
                    matches.isEmpty
                        ? const Text(PlaceSearchStrings.empty)
                        : _PlaceResults(matches: matches),
                  _ => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(PlaceSearchStrings.unavailable),
                      TextButton(
                        onPressed: controller.retry,
                        child: const Text(AppStrings.tryAgain),
                      ),
                    ],
                  ),
                },
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaceResults extends StatelessWidget {
  const _PlaceResults({required this.matches});

  final List<PlaceSuggestion> matches;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              PlaceSearchStrings.attribution,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                color: theme.brightness == Brightness.dark
                    ? Colors.white
                    : const Color(0xff5e5e5e),
                fontFamily: 'Roboto',
                fontSize: 14,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          for (final place in matches)
            ListTile(
              title: Text(place.mainText),
              subtitle: place.secondaryText.isEmpty
                  ? null
                  : Text(place.secondaryText),
              onTap: () => Navigator.of(context).pop(place),
            ),
        ],
      ),
    );
  }
}

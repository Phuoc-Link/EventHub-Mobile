import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/explore_strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/read_error_view.dart';
import '../../data/models/event_summary.dart';
import '../providers/explore_provider.dart';
import '../utils/explore_quick_filter.dart';
import '../widgets/event_card.dart';
import '../widgets/event_filter_sheet.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _scroll = ScrollController();
  late final TextEditingController _search;
  Timer? _searchTimer;
  ExploreQuickFilter? _quick = ExploreQuickFilter.upcoming;

  String get _query => _search.text.trim();
  bool get _queryTooLong => _query.runes.length > 255;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(
      text: ref.read(exploreProvider).filters.query,
    );
    _scroll.addListener(_loadMoreNearEnd);
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _searchTimer?.cancel();
    if (!_queryTooLong) {
      _searchTimer = Timer(const Duration(milliseconds: 400), _submitSearch);
    }
  }

  void _submitSearch() {
    _searchTimer?.cancel();
    if (_queryTooLong) return;
    final current = ref.read(exploreProvider).filters;
    unawaited(
      _applyFilters(
        ExploreFilters(
          query: _query,
          status: current.status,
          startDate: current.startDate,
          endDate: current.endDate,
        ),
      ),
    );
  }

  Future<void> _applyFilters(ExploreFilters filters) {
    if (filters == ref.read(exploreProvider).filters) return Future.value();

    // Đổi tiêu chí bắt đầu ở trang đầu và đưa danh sách về đầu màn hình.
    final result = ref.read(exploreProvider.notifier).applyFilters(filters);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    return result;
  }

  ExploreFilters _forQuick(ExploreQuickFilter filter, String query) {
    final range = filter.dateRange(DateTime.now());
    return ExploreFilters(
      query: query,
      startDate: _apiDate(range.startDate),
      endDate: _apiDate(range.endDate),
    );
  }

  void _pickQuick(ExploreQuickFilter value) {
    _searchTimer?.cancel();
    final current = ref.read(exploreProvider).filters;
    setState(() => _quick = value);
    unawaited(
      _applyFilters(_forQuick(value, _queryTooLong ? current.query : _query)),
    );
  }

  Future<void> _openFilters() async {
    FocusScope.of(context).unfocus();
    final current = ref.read(exploreProvider).filters;
    final selected = await showModalBottomSheet<AdvancedEventFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => EventFilterSheet(
        initialStatus: current.status,
        initialStartDate: _fromApiDate(current.startDate),
        initialEndDate: _fromApiDate(current.endDate),
      ),
    );
    if (!mounted || selected == null) return;

    _searchTimer?.cancel();
    final filters = ExploreFilters(
      query: _queryTooLong ? current.query : _query,
      status: selected.status,
      startDate: _apiDate(selected.startDate),
      endDate: _apiDate(selected.endDate),
    );
    setState(
      () => _quick = _hasFilters(filters) ? null : ExploreQuickFilter.upcoming,
    );
    await _applyFilters(filters);
  }

  Future<void> _refresh() {
    _searchTimer?.cancel();
    final current = ref.read(exploreProvider).filters;
    final query = _queryTooLong ? current.query : _query;
    final quick = _quick;
    // Tính lại ngày lọc nhanh nếu màn hình đã mở từ trước nửa đêm.
    final refreshed = quick == null
        ? ExploreFilters(
            query: query,
            status: current.status,
            startDate: current.startDate,
            endDate: current.endDate,
          )
        : _forQuick(quick, query);

    return refreshed == current
        ? ref.read(exploreProvider.notifier).refresh()
        : _applyFilters(refreshed);
  }

  Future<void> _refreshFromGesture() async {
    final state = ref.read(exploreProvider);
    if (_isRateLimited(state.error) || _isRateLimited(state.loadMoreError)) {
      // Nút thử lại hiển thị thời gian chờ từ header Retry-After.
      return;
    }
    await _refresh();
  }

  void _loadMoreNearEnd() {
    if (!mounted ||
        !_scroll.hasClients ||
        !_scroll.position.hasContentDimensions) {
      return;
    }
    final state = ref.read(exploreProvider);
    if (state.hasMore &&
        !state.isLoading &&
        !state.isRefreshing &&
        !state.isLoadingMore &&
        state.error == null &&
        state.loadMoreError == null &&
        _scroll.position.extentAfter < 280) {
      unawaited(ref.read(exploreProvider.notifier).loadMore());
    }
  }

  Future<void> _openEvent(EventSummary event) async {
    FocusScope.of(context).unfocus();
    final removed = await context.push<bool>(
      '/events/${event.id}?schedule=${event.representativeSchedule.id}',
    );
    if (mounted && removed == true) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(exploreProvider);
    final filters = state.filters;
    final error = state.error;
    final loadMoreError = state.loadMoreError;
    final fieldError = error is ApiException && filters.query == _query
        ? error.fieldErrors['q']?.firstOrNull
        : null;

    // Với trang ngắn, tải trang tiếp ngay cả khi danh sách chưa cuộn được.
    if (state.hasMore && !state.isLoading && !state.isLoadingMore) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadMoreNearEnd());
    }

    return RefreshIndicator(
      onRefresh: _refreshFromGesture,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(child: _searchBar(fieldError)),
          SliverToBoxAdapter(
            child: _QuickFilterRow(selected: _quick, onSelected: _pickQuick),
          ),
          if (_hasFilters(filters))
            SliverToBoxAdapter(
              child: _AppliedFilters(
                filters: filters,
                onClear: () => _pickQuick(ExploreQuickFilter.upcoming),
              ),
            ),
          if (state.isLoading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: _Loading(label: ExploreStrings.loading),
            )
          else if (state.items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: error == null
                    ? const _NoEvents()
                    : ReadErrorView(error: error, onRetry: _refresh),
              ),
            )
          else ...[
            if (error != null)
              SliverToBoxAdapter(
                child: ReadErrorView(
                  error: error,
                  compact: true,
                  onRetry: _refresh,
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              sliver: SliverList.builder(
                itemCount: state.items.length,
                itemBuilder: (_, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _card(state.items[index]),
                ),
              ),
            ),
            if (state.isLoadingMore)
              const SliverToBoxAdapter(
                child: _Loading(label: ExploreStrings.loadingMore),
              ),
            if (loadMoreError != null)
              SliverToBoxAdapter(
                child: ReadErrorView(
                  error: loadMoreError,
                  compact: true,
                  onRetry: ref.read(exploreProvider.notifier).loadMore,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _searchBar(String? fieldError) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Expanded(
          child: TextField(
            controller: _search,
            onChanged: _onSearchChanged,
            onSubmitted: (_) => _submitSearch(),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: ExploreStrings.searchHint,
              prefixIcon: const Icon(Icons.search),
              errorText: _queryTooLong
                  ? ExploreStrings.searchTooLong
                  : fieldError,
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: ExploreStrings.clearSearch,
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        setState(_search.clear);
                        _submitSearch();
                      },
                    ),
            ),
          ),
        ),
        IconButton.outlined(
          tooltip: ExploreStrings.filters,
          onPressed: _openFilters,
          icon: const Icon(Icons.tune),
          style: IconButton.styleFrom(minimumSize: const Size(48, 52)),
        ),
      ],
    ),
  );

  Widget _card(EventSummary event) {
    // Buổi đại diện do máy chủ chọn, kể cả khi nằm ngoài khoảng ngày lọc.
    final schedule = event.representativeSchedule;
    return EventCard(
      title: event.title,
      imageUrl: event.imageUrl,
      status: event.status,
      schedules: [
        (
          date: schedule.date,
          startTime: schedule.startTime,
          endTime: schedule.endTime,
          location: schedule.location,
        ),
      ],
      onTap: () => _openEvent(event),
    );
  }
}

String? _apiDate(DateTime? date) =>
    date == null ? null : DateFormatter.formatApiDate(date);

DateTime? _fromApiDate(String? date) =>
    date == null ? null : DateFormatter.parseApiDate(date);

bool _hasFilters(ExploreFilters filters) =>
    filters.status != null ||
    filters.startDate != null ||
    filters.endDate != null;

bool _isRateLimited(Object? error) =>
    error is ApiException && error.httpStatus == 429;

class _QuickFilterRow extends StatelessWidget {
  const _QuickFilterRow({required this.selected, required this.onSelected});

  final ExploreQuickFilter? selected;
  final ValueChanged<ExploreQuickFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        spacing: 8,
        children: [
          for (final value in ExploreQuickFilter.values)
            ChoiceChip(
              label: Text(value.label),
              selected: selected == value,
              onSelected: (_) => onSelected(value),
              showCheckmark: false,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              backgroundColor: colors.surface,
              selectedColor: colors.primary,
              labelStyle: TextStyle(
                color: selected == value ? colors.onPrimary : colors.onSurface,
              ),
              side: BorderSide(
                color: selected == value
                    ? colors.primary
                    : colors.outlineVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class _AppliedFilters extends StatelessWidget {
  const _AppliedFilters({required this.filters, required this.onClear});

  final ExploreFilters filters;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final from = _fromApiDate(filters.startDate);
    final to = _fromApiDate(filters.endDate);
    final range = ExploreStrings.dateRange(
      from: from == null ? null : DateFormatter.displayDate(from),
      to: to == null ? null : DateFormatter.displayDate(to),
    );
    final labels = [
      if (filters.status case final status?) status.label,
      if (range.isNotEmpty) range,
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Text(
              ExploreStrings.appliedFilters(labels.join(' · ')),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          TextButton(
            onPressed: onClear,
            child: const Text(ExploreStrings.clearFilters),
          ),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: CircularProgressIndicator(semanticsLabel: label),
    ),
  );
}

class _NoEvents extends StatelessWidget {
  const _NoEvents();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.event_busy_outlined,
            size: 40,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(ExploreStrings.emptyTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          const Text(ExploreStrings.emptyHint, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

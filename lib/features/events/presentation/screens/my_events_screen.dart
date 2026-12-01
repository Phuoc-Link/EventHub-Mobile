import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/my_events_strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/read_error_view.dart';
import '../../data/models/my_event_summary.dart';
import '../providers/my_events_provider.dart';
import '../widgets/event_card.dart';

class MyEventsScreen extends ConsumerStatefulWidget {
  const MyEventsScreen({super.key});

  @override
  ConsumerState<MyEventsScreen> createState() => _MyEventsScreenState();
}

class _MyEventsScreenState extends ConsumerState<MyEventsScreen> {
  final _scroll = ScrollController();

  MyEventsController get _controller => ref.read(myEventsProvider.notifier);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_loadNearEnd);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _loadNearEnd() {
    if (!mounted ||
        !_scroll.hasClients ||
        !_scroll.position.hasContentDimensions ||
        _scroll.position.extentAfter >= 280) {
      return;
    }
    final state = ref.read(myEventsProvider);
    if (state.hasMore &&
        !state.isLoading &&
        !state.isRefreshing &&
        !state.isLoadingMore &&
        state.error == null &&
        state.loadMoreError == null) {
      unawaited(_controller.loadMore());
    }
  }

  Future<void> _refreshFromGesture() async {
    final state = ref.read(myEventsProvider);
    if (_isRateLimited(state.error) || _isRateLimited(state.loadMoreError)) {
      // Nút Thử lại hiển thị thời gian chờ do server trả về.
      return;
    }
    await _controller.refresh();
  }

  bool _isRateLimited(Object? error) =>
      error is ApiException && error.httpStatus == 429;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myEventsProvider);
    final error = state.error;
    final loadMoreError = state.loadMoreError;

    ref.listen(
      myEventsProvider.select((state) => state.items.firstOrNull?.id),
      (previous, current) {
        if (previous != null && current != null) {
          // Khi có sự kiện mới, đưa người dùng về đầu danh sách để thấy ngay.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
          });
        }
      },
    );

    if (state.hasMore && !state.isLoadingMore && !state.isRefreshing) {
      // Trang ngắn vẫn có thể có trang tiếp theo dù chưa cuộn được.
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadNearEnd());
    }

    return RefreshIndicator(
      onRefresh: _refreshFromGesture,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Semantics(
                header: true,
                child: Text(
                  AppStrings.manageEvents,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
          ),
          if (state.isLoading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: _EventsLoading(label: MyEventsStrings.loading),
            )
          else if (state.items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: error == null
                    ? const _NoMyEvents()
                    : ReadErrorView(error: error, onRetry: _controller.refresh),
              ),
            )
          else ...[
            if (error != null)
              SliverToBoxAdapter(
                child: ReadErrorView(
                  error: error,
                  compact: true,
                  onRetry: _controller.refresh,
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              sliver: SliverList.builder(
                itemCount: state.items.length,
                itemBuilder: (_, index) => _eventCard(state.items[index]),
              ),
            ),
            if (state.isLoadingMore)
              const SliverToBoxAdapter(
                child: _EventsLoading(label: MyEventsStrings.loadingMore),
              ),
            if (loadMoreError != null)
              SliverToBoxAdapter(
                child: ReadErrorView(
                  error: loadMoreError,
                  compact: true,
                  onRetry: _controller.loadMore,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _eventCard(MyEventSummary event) => Padding(
    key: ValueKey(event.id),
    padding: const EdgeInsets.only(bottom: 16),
    child: EventCard(
      title: event.title,
      imageUrl: event.imageUrl,
      status: event.status,
      schedules: [
        for (final schedule in event.schedules)
          (
            date: schedule.date,
            startTime: schedule.startTime,
            endTime: schedule.endTime,
            location: schedule.location,
          ),
      ],
      onTap: () => context.push<void>('/events/${event.id}'),
    ),
  );
}

class _EventsLoading extends StatelessWidget {
  const _EventsLoading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: CircularProgressIndicator(semanticsLabel: label),
    ),
  );
}

class _NoMyEvents extends StatelessWidget {
  const _NoMyEvents();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          MyEventsStrings.emptyTitle,
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        const Text(MyEventsStrings.emptyHint, textAlign: TextAlign.center),
      ],
    ),
  );
}

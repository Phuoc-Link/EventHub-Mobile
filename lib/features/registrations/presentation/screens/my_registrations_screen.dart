import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/registration_strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/read_error_view.dart';
import '../../../events/presentation/widgets/event_card.dart';
import '../../data/models/registered_event.dart';
import '../providers/my_registrations_provider.dart';

class MyRegistrationsScreen extends ConsumerStatefulWidget {
  const MyRegistrationsScreen({super.key});

  @override
  ConsumerState<MyRegistrationsScreen> createState() =>
      _MyRegistrationsScreenState();
}

class _MyRegistrationsScreenState extends ConsumerState<MyRegistrationsScreen> {
  final _scroll = ScrollController();

  MyRegistrationsController get _controller =>
      ref.read(myRegistrationsProvider.notifier);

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
    final state = ref.read(myRegistrationsProvider);
    if (state.hasMore && state.error == null && state.loadMoreError == null) {
      unawaited(_controller.loadMore());
    }
  }

  Future<void> _refreshFromGesture() {
    final state = ref.read(myRegistrationsProvider);
    if (_isRateLimited(state.error) || _isRateLimited(state.loadMoreError)) {
      // Nút Thử lại vẫn chịu thời gian chờ do server trả về.
      return Future.value();
    }
    return _controller.refresh();
  }

  bool _isRateLimited(Object? error) =>
      error is ApiException && error.httpStatus == 429;

  Future<void> _openEvent(RegisteredEvent event) async {
    final firstSchedule = event.schedules.firstOrNull;
    final path = '/events/${event.id}';
    final removed = await context.push<bool>(
      firstSchedule == null ? path : '$path?schedule=${firstSchedule.id}',
    );
    if (mounted && removed == true) await _controller.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myRegistrationsProvider);
    final error = state.error;
    final loadMoreError = state.loadMoreError;
    if (state.hasMore &&
        !state.isLoading &&
        !state.isRefreshing &&
        !state.isLoadingMore &&
        error == null &&
        loadMoreError == null) {
      // Trang ngắn cũng cần tải tiếp dù chưa đủ nội dung để cuộn.
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadNearEnd());
    }

    return RefreshIndicator(
      onRefresh: _refreshFromGesture,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (state.isLoading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: _RegistrationLoading(
                label: RegistrationListStrings.loading,
              ),
            )
          else if (state.items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: error == null
                    ? const _NoRegistrations()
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              sliver: SliverList.builder(
                itemCount: state.items.length,
                itemBuilder: (_, index) => _eventCard(state.items[index]),
              ),
            ),
            if (state.isLoadingMore)
              const SliverToBoxAdapter(
                child: _RegistrationLoading(
                  label: RegistrationListStrings.loadingMore,
                ),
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

  Widget _eventCard(RegisteredEvent event) => Padding(
    key: ValueKey(event.id),
    padding: const EdgeInsets.only(bottom: 16),
    child: EventCard(
      title: event.title,
      imageUrl: event.imageUrl,
      status: event.status,
      // API đã chọn các đăng ký còn hiệu lực, kể cả buổi đã kết thúc.
      schedules: [
        for (final schedule in event.schedules)
          (
            date: schedule.date,
            startTime: schedule.startTime,
            endTime: schedule.endTime,
            location: schedule.location,
          ),
      ],
      onTap: () => _openEvent(event),
    ),
  );
}

class _RegistrationLoading extends StatelessWidget {
  const _RegistrationLoading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: CircularProgressIndicator(semanticsLabel: label),
    ),
  );
}

class _NoRegistrations extends StatelessWidget {
  const _NoRegistrations();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.confirmation_number_outlined,
            size: 40,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            RegistrationListStrings.emptyTitle,
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => context.go('/explore'),
            child: const Text(RegistrationListStrings.explore),
          ),
        ],
      ),
    );
  }
}

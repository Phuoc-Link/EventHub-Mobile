import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/participant_strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/read_error_view.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../events/presentation/providers/event_detail_provider.dart';
import '../providers/participants_provider.dart';

class ScheduleParticipantsScreen extends ConsumerWidget {
  const ScheduleParticipantsScreen({
    super.key,
    required this.eventId,
    required this.scheduleId,
  });

  final int eventId;
  final int scheduleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = eventDetailProvider(eventId);
    final viewerId = ref.watch(authProvider.select((state) => state.user?.id));
    final event = ref.watch(detail);

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/events/$eventId?schedule=$scheduleId');
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(ParticipantStrings.title),
        leading: BackButton(onPressed: goBack),
      ),
      body: event.when(
        loading: () => const _LoadingParticipants(),
        error: (error, _) => Center(
          child: ReadErrorView(
            error: error,
            onRetry: () => ref.invalidate(detail),
            onNotFound: goBack,
          ),
        ),
        data: (event) {
          // Kiểm tra chủ sự kiện cả khi màn hình được mở bằng đường dẫn trực tiếp.
          if (viewerId != event.creator.id) {
            return _Unavailable(
              message: ParticipantStrings.ownerOnly,
              onBack: goBack,
            );
          }
          final schedule = event.schedules
              .where((item) => item.id == scheduleId)
              .firstOrNull;
          if (schedule == null) {
            return _Unavailable(
              message: ParticipantStrings.missingSchedule,
              onBack: goBack,
            );
          }
          return SafeArea(
            top: false,
            child: _ParticipantTable(
              title: event.title,
              date: DateFormatter.displayWeekdayDate(
                DateFormatter.parseApiDate(schedule.date),
              ),
              scheduleId: scheduleId,
              onScheduleMissing: () {
                ref.invalidate(detail);
                goBack();
              },
            ),
          );
        },
      ),
    );
  }
}

class _ParticipantTable extends ConsumerWidget {
  const _ParticipantTable({
    required this.title,
    required this.date,
    required this.scheduleId,
    required this.onScheduleMissing,
  });

  final String title;
  final String date;
  final int scheduleId;
  final VoidCallback onScheduleMissing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = participantsProvider(scheduleId);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final loadError = state.error;
    final moreError = state.loadMoreError;
    final error = loadError ?? moreError;

    if (error case ApiException(httpStatus: 404)) {
      return _Unavailable(
        message: ParticipantStrings.missingSchedule,
        onBack: onScheduleMissing,
      );
    }
    if (error case ApiException(httpStatus: 401 || 403)) {
      // Nếu quyền vừa đổi, ẩn cả các dòng đã tải trước đó.
      return Center(
        child: ReadErrorView(error: error, onRetry: controller.refresh),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        // Dùng nút Thử lại để tôn trọng thời gian chờ của API.
        if (error is! ApiException || error.httpStatus != 429) {
          await controller.refresh();
        }
      },
      child: CustomScrollView(
        key: ValueKey(scheduleId),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(title, style: theme.textTheme.titleLarge),
                  Text(date, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            sliver: DecoratedSliver(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.outlineVariant),
              ),
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(child: _TableHeading(total: state.total)),
                  if (state.isLoading)
                    const SliverToBoxAdapter(child: _LoadingParticipants())
                  else ...[
                    if (loadError != null)
                      SliverToBoxAdapter(
                        child: ReadErrorView(
                          error: loadError,
                          compact: true,
                          onRetry: controller.refresh,
                        ),
                      ),
                    if (state.items.isEmpty && loadError == null)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            ParticipantStrings.noParticipants,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    SliverList.builder(
                      itemCount: state.items.length,
                      itemBuilder: (_, index) =>
                          _ParticipantRow(row: state.items[index]),
                    ),
                    if (state.hasMore && loadError == null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Center(
                            child: switch ((state.isLoadingMore, moreError)) {
                              (true, _) => const _LoadingParticipants(
                                label: ParticipantStrings.loadingMore,
                              ),
                              (false, final failure?) => ReadErrorView(
                                error: failure,
                                compact: true,
                                onRetry: controller.loadMore,
                              ),
                              _ => OutlinedButton(
                                onPressed: state.isRefreshing
                                    ? null
                                    : controller.loadMore,
                                child: const Text(ParticipantStrings.loadMore),
                              ),
                            },
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TableHeading extends StatelessWidget {
  const _TableHeading({required this.total});

  final int? total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Expanded(
                flex: 3,
                child: Semantics(
                  header: true,
                  child: Text(
                    ParticipantStrings.listTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ),
              if (total case final count?)
                Flexible(
                  flex: 2,
                  child: Text(
                    ParticipantStrings.total(count),
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ),
        const _TableRow(
          number: ParticipantStrings.rowNumber,
          name: AppStrings.fullName,
          email: AppStrings.email,
          time: ParticipantStrings.registeredAt,
          isHeading: true,
        ),
      ],
    );
  }
}

class _ParticipantRow extends StatelessWidget {
  const _ParticipantRow({required this.row});

  final NumberedParticipant row;

  @override
  Widget build(BuildContext context) {
    final participant = row.participant;
    final time = DateFormatter.displayTimestamp(participant.registeredAt);
    return LayoutBuilder(
      builder: (_, constraints) => _TableRow(
        number: '${row.number}',
        name: participant.fullName,
        email: participant.email,
        time: constraints.maxWidth < 480 ? time.replaceFirst(' ', '\n') : time,
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.number,
    required this.name,
    required this.email,
    required this.time,
    this.isHeading = false,
  });

  final String number;
  final String name;
  final String email;
  final String time;
  final bool isHeading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = isHeading
        ? theme.textTheme.labelMedium
        : theme.textTheme.bodySmall;

    Widget cell(String value) => Semantics(
      header: isHeading,
      child: Text(value, style: style),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isHeading ? theme.colorScheme.surfaceContainer : null,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Expanded(flex: 1, child: cell(number)),
            Expanded(flex: 2, child: cell(name)),
            Expanded(flex: 3, child: cell(email)),
            Expanded(flex: 2, child: cell(time)),
          ],
        ),
      ),
    );
  }
}

class _LoadingParticipants extends StatelessWidget {
  const _LoadingParticipants({this.label = ParticipantStrings.loading});

  final String label;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: CircularProgressIndicator(semanticsLabel: label),
    ),
  );
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.message, required this.onBack});

  final String message;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Text(message, textAlign: TextAlign.center),
          OutlinedButton(
            onPressed: onBack,
            child: const Text(AppStrings.goBack),
          ),
        ],
      ),
    ),
  );
}

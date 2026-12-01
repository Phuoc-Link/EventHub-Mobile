import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/account_avatar.dart';
import '../../../../core/widgets/event_cover.dart';
import '../../../../core/widgets/read_error_view.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/creator_model.dart';
import '../../data/models/event_detail.dart';
import '../../data/models/schedule_model.dart';
import '../providers/event_detail_provider.dart';

class EventDetailScreen extends ConsumerStatefulWidget {
  const EventDetailScreen({
    super.key,
    required this.eventId,
    this.initialScheduleId,
  });

  final int eventId;
  final int? initialScheduleId;

  @override
  ConsumerState<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends ConsumerState<EventDetailScreen> {
  int? _chosenScheduleId;

  @override
  void didUpdateWidget(EventDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.eventId != oldWidget.eventId ||
        widget.initialScheduleId != oldWidget.initialScheduleId) {
      _chosenScheduleId = null;
    }
  }

  void _goBack({bool refreshExplore = false}) {
    if (context.canPop()) {
      context.pop(refreshExplore);
    } else {
      context.go('/explore');
    }
  }

  ScheduleModel? _selectedSchedule(EventDetail event) {
    final id = _chosenScheduleId ?? widget.initialScheduleId;
    // Khi không có ngày gợi ý hợp lệ, dùng thứ tự lịch đã được server sắp xếp.
    return event.schedules.where((schedule) => schedule.id == id).firstOrNull ??
        event.schedules
            .where((schedule) => schedule.status != ScheduleStatus.ended)
            .firstOrNull ??
        event.schedules.firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final provider = eventDetailProvider(widget.eventId);
    final result = ref.watch(provider);
    final viewerId = ref.watch(authProvider.select((auth) => auth.user?.id));
    final event = result.asData?.value;
    final selected = event == null ? null : _selectedSchedule(event);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.eventDetails),
        leading: BackButton(onPressed: _goBack),
      ),
      body: result.when(
        data: (event) => _EventContent(
          event: event,
          selected: selected,
          onSelect: (id) => setState(() => _chosenScheduleId = id),
        ),
        error: (error, _) => Center(
          child: SingleChildScrollView(
            child: ReadErrorView(
              error: error,
              onRetry: () => ref.invalidate(provider),
              onNotFound: () => _goBack(refreshExplore: true),
            ),
          ),
        ),
        loading: () => const Center(
          child: CircularProgressIndicator(
            semanticsLabel: AppStrings.loadingDetails,
          ),
        ),
      ),
      bottomNavigationBar:
          event != null &&
              selected != null &&
              viewerId != null &&
              viewerId != event.creator.id
          ? _ScheduleFooter(schedule: selected, eventStatus: event.status)
          : null,
    );
  }
}

class _EventContent extends StatelessWidget {
  const _EventContent({
    required this.event,
    required this.selected,
    required this.onSelect,
  });

  final EventDetail event;
  final ScheduleModel? selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final schedule = selected;

    return SafeArea(
      top: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          EventCover(url: event.imageUrl),
          const SizedBox(height: 16),
          Text(event.title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: StatusBadge.event(event.status),
          ),
          const SizedBox(height: 24),
          const _SectionTitle(AppStrings.eventSchedule),
          const SizedBox(height: 8),
          if (schedule == null)
            const Text(AppStrings.noEventSchedules)
          else ...[
            _ScheduleDays(
              schedules: event.schedules,
              selectedId: schedule.id,
              onSelect: onSelect,
            ),
            const SizedBox(height: 8),
            _ScheduleOverview(schedule: schedule),
          ],
          const SizedBox(height: 24),
          const _SectionTitle(AppStrings.aboutEvent),
          const SizedBox(height: 8),
          Text(event.description, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 24),
          const _SectionTitle(AppStrings.eventOrganizer),
          const SizedBox(height: 8),
          _OrganizerCard(creator: event.creator),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _ScheduleDays extends StatefulWidget {
  const _ScheduleDays({
    required this.schedules,
    required this.selectedId,
    required this.onSelect,
  });

  final List<ScheduleModel> schedules;
  final int selectedId;
  final ValueChanged<int> onSelect;

  @override
  State<_ScheduleDays> createState() => _ScheduleDaysState();
}

class _ScheduleDaysState extends State<_ScheduleDays> {
  final _selectedChip = GlobalKey();

  @override
  void initState() {
    super.initState();
    _revealSelectedDay();
  }

  @override
  void didUpdateWidget(_ScheduleDays oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedId != widget.selectedId) _revealSelectedDay();
  }

  void _revealSelectedDay() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final chipContext = _selectedChip.currentContext;
      final target = chipContext?.findRenderObject();
      if (chipContext == null || target == null) return;

      // Chỉ cuộn hàng ngày để giữ nguyên vị trí dọc của màn chi tiết.
      Scrollable.maybeOf(chipContext)?.position.ensureVisible(
        target,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          for (final schedule in widget.schedules)
            ChoiceChip(
              key: schedule.id == widget.selectedId ? _selectedChip : null,
              label: Text(
                DateFormatter.displayShortDate(
                  DateFormatter.parseApiDate(schedule.date),
                ),
              ),
              labelStyle: TextStyle(
                color: schedule.id == widget.selectedId
                    ? colors.onPrimary
                    : colors.onSurface,
              ),
              selected: schedule.id == widget.selectedId,
              selectedColor: colors.primary,
              showCheckmark: false,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (_) => widget.onSelect(schedule.id),
            ),
        ],
      ),
    );
  }
}

class _ScheduleOverview extends StatelessWidget {
  const _ScheduleOverview({required this.schedule});

  final ScheduleModel schedule;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = DateFormatter.parseApiDate(schedule.date);
    final start = DateFormatter.displayTime(
      DateFormatter.parseApiTime(schedule.startTime),
    );
    final end = DateFormatter.displayTime(
      DateFormatter.parseApiTime(schedule.endTime),
    );

    return Card(
      shape: RoundedRectangleBorder(
        side: BorderSide(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Text(
              DateFormatter.displayWeekdayDate(date),
              style: theme.textTheme.titleMedium,
            ),
            _ScheduleFact(icon: Icons.schedule_outlined, text: '$start – $end'),
            _ScheduleFact(icon: Icons.place_outlined, text: schedule.location),
            _ScheduleFact(
              icon: Icons.groups_outlined,
              text: AppStrings.registrationCount(
                schedule.registeredCount,
                schedule.capacity,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleFact extends StatelessWidget {
  const _ScheduleFact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      spacing: 8,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
        Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
      ],
    );
  }
}

class _OrganizerCard extends StatelessWidget {
  const _OrganizerCard({required this.creator});

  final CreatorModel creator;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          spacing: 12,
          children: [
            AccountAvatar(url: creator.avatarUrl, diameter: 50),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(creator.fullName, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(creator.email, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleFooter extends StatelessWidget {
  const _ScheduleFooter({required this.schedule, required this.eventStatus});

  final ScheduleModel schedule;
  final EventStatus eventStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final status = switch (schedule.status) {
      _ when eventStatus == EventStatus.cancelled =>
        EventStatus.cancelled.label,
      ScheduleStatus.open => AppStrings.remainingSeats(schedule.remainingSlots),
      _ => schedule.status.label,
    };
    final registrationNotice =
        schedule.myRegistration?.status == RegistrationStatus.active
        ? schedule.canCancelRegistration
              ? RegistrationStatus.active.label
              : AppStrings.alreadyRegistered
        : null;

    return Material(
      color: colors.surface,
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: colors.outlineVariant)),
          ),
          child: Row(
            spacing: 12,
            children: [
              Icon(Icons.event_outlined, color: colors.primary, size: 20),
              Expanded(
                child: Text(
                  DateFormatter.displayDate(
                    DateFormatter.parseApiDate(schedule.date),
                  ),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      status,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.titleMedium,
                    ),
                    if (registrationNotice != null)
                      Text(registrationNotice, textAlign: TextAlign.end),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

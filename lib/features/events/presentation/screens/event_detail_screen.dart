import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../core/widgets/account_avatar.dart';
import '../../../../core/widgets/event_cover.dart';
import '../../../../core/widgets/read_error_view.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../registrations/presentation/providers/registration_actions_provider.dart';
import '../../../registrations/presentation/widgets/schedule_registration_bar.dart';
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
  bool _confirmingCancellation = false;

  @override
  void didUpdateWidget(EventDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.eventId != oldWidget.eventId ||
        widget.initialScheduleId != oldWidget.initialScheduleId) {
      _chosenScheduleId = null;
    }
  }

  void _goBack({bool refreshList = false}) {
    if (context.canPop()) {
      context.pop(refreshList);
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

  Future<void> _cancelRegistration(ScheduleModel schedule) async {
    if (_confirmingCancellation) return;
    _confirmingCancellation = true;
    final date = DateFormatter.displayDate(
      DateFormatter.parseApiDate(schedule.date),
    );
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text(AppStrings.confirmRegistrationCancellation),
          content: Text(AppStrings.registrationCancellationQuestion(date)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(AppStrings.keepRegistration),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(AppStrings.cancelRegistration),
            ),
          ],
        ),
      );
      if (mounted && confirmed == true) {
        await _writeRegistration(schedule, cancel: true);
      }
    } finally {
      _confirmingCancellation = false;
    }
  }

  Future<void> _writeRegistration(
    ScheduleModel schedule, {
    required bool cancel,
  }) async {
    final actions = ref.read(
      registrationActionsProvider(widget.eventId).notifier,
    );
    try {
      final registration = await (cancel
          ? actions.cancel(schedule.id)
          : actions.register(schedule.id));
      if (!mounted || registration == null) return;

      final date = DateFormatter.displayDate(
        DateFormatter.parseApiDate(schedule.date),
      );
      ToastHelper.show(
        context,
        cancel
            ? AppStrings.registrationCancelled(date)
            : AppStrings.registrationSaved(date),
        type: ToastType.success,
      );
    } on ApiException catch (error) {
      // Hết phiên đăng nhập được interceptor xử lý và báo ở màn Đăng nhập.
      if (!mounted || error.httpStatus == 401) return;
      ToastHelper.show(
        context,
        error.message,
        type: error.httpStatus == 409 || error.httpStatus == 429
            ? ToastType.warning
            : ToastType.error,
      );
    } on NetworkException catch (error) {
      if (mounted) {
        ToastHelper.show(context, error.message, type: ToastType.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = eventDetailProvider(widget.eventId);
    final result = ref.watch(provider);
    final viewerId = ref.watch(authProvider.select((auth) => auth.user?.id));
    final event = result.hasError ? null : result.value;
    final selected = event == null ? null : _selectedSchedule(event);
    final actions =
        event != null &&
            selected != null &&
            viewerId != null &&
            viewerId != event.creator.id
        ? ref.watch(registrationActionsProvider(widget.eventId))
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.eventDetails),
        leading: BackButton(onPressed: _goBack),
      ),
      body: result.when(
        data: (event) => _EventContent(
          event: event,
          selected: _selectedSchedule(event),
          onSelect: (id) => setState(() => _chosenScheduleId = id),
        ),
        error: (error, _) => Center(
          child: SingleChildScrollView(
            child: ReadErrorView(
              error: error,
              onRetry: () => ref.invalidate(provider),
              onNotFound: () => _goBack(refreshList: true),
            ),
          ),
        ),
        loading: () => const Center(
          child: CircularProgressIndicator(
            semanticsLabel: AppStrings.loadingDetails,
          ),
        ),
      ),
      bottomNavigationBar: event != null && selected != null && actions != null
          ? ScheduleRegistrationBar(
              schedule: selected,
              eventStatus: event.status,
              isSubmitting: actions.isSubmitting || result.isLoading,
              retryAfterSeconds: actions.retryAfterSeconds,
              onRegister: () => _writeRegistration(selected, cancel: false),
              onCancel: () => _cancelRegistration(selected),
            )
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

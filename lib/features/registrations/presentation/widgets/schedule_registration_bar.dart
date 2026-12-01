import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../events/data/models/schedule_model.dart';

class ScheduleRegistrationBar extends StatelessWidget {
  const ScheduleRegistrationBar({
    super.key,
    required this.schedule,
    required this.eventStatus,
    required this.isSubmitting,
    required this.retryAfterSeconds,
    required this.onRegister,
    required this.onCancel,
  });

  final ScheduleModel schedule;
  final EventStatus eventStatus;
  final bool isSubmitting;
  final int retryAfterSeconds;
  final VoidCallback onRegister;
  final VoidCallback onCancel;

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
    final registration = schedule.myRegistration?.status;
    final registrationNotice = registration == RegistrationStatus.active
        ? schedule.canCancelRegistration
              ? RegistrationStatus.active.label
              : AppStrings.alreadyRegistered
        : null;
    final canCancel = schedule.canCancelRegistration;
    final actionLabel = switch ((
      canCancel,
      schedule.canRegister,
      registration,
    )) {
      (true, _, _) => AppStrings.cancelRegistration,
      (false, true, RegistrationStatus.cancelled) =>
        AppStrings.registerScheduleAgain,
      (false, true, _) => AppStrings.registerSchedule,
      _ => null,
    };

    return Material(
      color: colors.surface,
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: colors.outlineVariant)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Row(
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
              if (actionLabel != null)
                _actionButton(context, label: actionLabel, cancel: canCancel),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionButton(
    BuildContext context, {
    required String label,
    required bool cancel,
  }) {
    final blocked = isSubmitting || retryAfterSeconds > 0;
    final content = isSubmitting
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: AppStrings.savingRegistration,
            ),
          )
        : Text(
            retryAfterSeconds > 0
                ? AppStrings.retryAfter(retryAfterSeconds)
                : label,
            textAlign: TextAlign.center,
          );
    // Cờ từ API quyết định nút nào xuất hiện. Trạng thái gửi chỉ khóa thao tác.
    return cancel
        ? OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: blocked ? null : onCancel,
            child: content,
          )
        : FilledButton(onPressed: blocked ? null : onRegister, child: content);
  }
}

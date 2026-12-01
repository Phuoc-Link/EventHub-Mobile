import 'package:material_ui/material_ui.dart';

import '../constants/app_enums.dart';
import '../theme/app_theme.dart';

enum _Tone { success, warning, error, info, neutral }

class StatusBadge extends StatelessWidget {
  const StatusBadge._(this.label, this._tone, {super.key});

  factory StatusBadge.event(EventStatus status, {Key? key}) {
    return StatusBadge._(status.label, switch (status) {
      EventStatus.open => _Tone.success,
      EventStatus.closed => _Tone.warning,
      EventStatus.ended || EventStatus.unknown => _Tone.neutral,
      EventStatus.cancelled => _Tone.error,
    }, key: key);
  }

  factory StatusBadge.schedule(ScheduleStatus status, {Key? key}) {
    return StatusBadge._(status.label, switch (status) {
      ScheduleStatus.open => _Tone.success,
      ScheduleStatus.full => _Tone.warning,
      ScheduleStatus.ongoing => _Tone.info,
      ScheduleStatus.ended || ScheduleStatus.unknown => _Tone.neutral,
    }, key: key);
  }

  final String label;
  final _Tone _tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final feedback = theme.extension<FeedbackColors>();
    final color = switch (_tone) {
      _Tone.success => feedback?.success ?? colors.tertiary,
      _Tone.warning => feedback?.warning ?? colors.tertiary,
      _Tone.error => feedback?.error ?? colors.error,
      _Tone.info => feedback?.info ?? colors.primary,
      _Tone.neutral => colors.onSurfaceVariant,
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: .10), colors.surface),
        borderRadius: const BorderRadius.all(Radius.circular(16)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

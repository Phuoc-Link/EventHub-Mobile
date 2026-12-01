import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/event_cover.dart';
import '../../../../core/widgets/status_badge.dart';

typedef EventCardSchedule = ({
  String date,
  String startTime,
  String endTime,
  String location,
});

class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.status,
    required this.schedules,
    required this.onTap,
  });

  final String title;
  final String? imageUrl;
  final EventStatus status;
  final List<EventCardSchedule> schedules;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(16));
    final theme = Theme.of(context);

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EventCover(url: imageUrl, borderRadius: radius),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              for (final schedule in schedules) ...[
                const SizedBox(height: 6),
                _EventScheduleLines(schedule: schedule),
              ],
              const SizedBox(height: 8),
              StatusBadge.event(status),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventScheduleLines extends StatelessWidget {
  const _EventScheduleLines({required this.schedule});

  final EventCardSchedule schedule;

  @override
  Widget build(BuildContext context) {
    final date = DateFormatter.displayDate(
      DateFormatter.parseApiDate(schedule.date),
    );
    final start = DateFormatter.displayTime(
      DateFormatter.parseApiTime(schedule.startTime),
    );
    final end = DateFormatter.displayTime(
      DateFormatter.parseApiTime(schedule.endTime),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _InfoLine(
          icon: Icons.calendar_today_outlined,
          text: '$date · $start–$end',
        ),
        const SizedBox(height: 4),
        _InfoLine(icon: Icons.location_on_outlined, text: schedule.location),
      ],
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

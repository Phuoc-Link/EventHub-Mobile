import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/constants/explore_strings.dart';
import '../../../../core/utils/date_formatter.dart';

typedef AdvancedEventFilters = ({
  EventStatus? status,
  DateTime? startDate,
  DateTime? endDate,
});

class EventFilterSheet extends StatefulWidget {
  const EventFilterSheet({
    super.key,
    this.initialStatus,
    this.initialStartDate,
    this.initialEndDate,
  });

  final EventStatus? initialStatus;
  final DateTime? initialStartDate;
  final DateTime? initialEndDate;

  @override
  State<EventFilterSheet> createState() => _EventFilterSheetState();
}

class _EventFilterSheetState extends State<EventFilterSheet> {
  static const _statuses = [
    EventStatus.open,
    EventStatus.closed,
    EventStatus.ended,
    EventStatus.cancelled,
  ];

  EventStatus? _status;
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
    _startDate = widget.initialStartDate;
    _endDate = widget.initialEndDate;
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now().toUtc().add(DateFormatter.vietnamOffset);
    final existingDate = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      currentDate: now,
      initialDate: existingDate ?? now,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (!mounted || picked == null) return;

    // Lưu ngày đã chọn dưới dạng thành phần lịch, độc lập múi giờ thiết bị.
    final selected = DateTime.utc(picked.year, picked.month, picked.day);
    setState(() {
      if (isStart) {
        _startDate = selected;
      } else {
        _endDate = selected;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final invalidRange =
        _startDate != null &&
        _endDate != null &&
        _startDate!.isAfter(_endDate!);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(ExploreStrings.filters, style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _status?.apiValue ?? '',
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: ExploreStrings.status,
              ),
              items: [
                const DropdownMenuItem(
                  value: '',
                  child: Text(ExploreStrings.defaultStatus),
                ),
                for (final status in _statuses)
                  DropdownMenuItem(
                    value: status.apiValue,
                    child: Text(status.label),
                  ),
              ],
              onChanged: (value) => setState(
                () => _status = (value == null || value.isEmpty)
                    ? null
                    : EventStatus.fromJson(value),
              ),
            ),
            const SizedBox(height: 16),
            _DateFilter(
              label: ExploreStrings.fromDate,
              clearLabel: ExploreStrings.clearStartDate,
              value: _startDate,
              onPick: () => _pickDate(isStart: true),
              onClear: () => setState(() => _startDate = null),
            ),
            const SizedBox(height: 12),
            _DateFilter(
              label: ExploreStrings.toDate,
              clearLabel: ExploreStrings.clearEndDate,
              value: _endDate,
              onPick: () => _pickDate(isStart: false),
              onClear: () => setState(() => _endDate = null),
            ),
            if (invalidRange)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  ExploreStrings.invalidDateRange,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: invalidRange
                  ? null
                  : () => Navigator.of(context).pop<AdvancedEventFilters>((
                      status: _status,
                      startDate: _startDate,
                      endDate: _endDate,
                    )),
              child: const Text(ExploreStrings.applyFilters),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateFilter extends StatelessWidget {
  const _DateFilter({
    required this.label,
    required this.clearLabel,
    required this.value,
    required this.onPick,
    required this.onClear,
  });

  final String label;
  final String clearLabel;
  final DateTime? value;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final date = value;
    final labelStyle = Theme.of(context).textTheme.titleSmall;
    final valueText = date == null
        ? ExploreStrings.chooseDate
        : DateFormatter.displayDate(date);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: labelStyle),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onPick,
                style: OutlinedButton.styleFrom(
                  alignment: AlignmentDirectional.centerStart,
                ),
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(valueText, softWrap: true),
              ),
            ),
            if (date != null)
              IconButton(
                tooltip: clearLabel,
                onPressed: onClear,
                icon: const Icon(Icons.clear),
              ),
          ],
        ),
      ],
    );
  }
}

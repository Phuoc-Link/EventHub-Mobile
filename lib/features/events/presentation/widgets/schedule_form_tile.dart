import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/event_form_field_strings.dart';
import '../../../../core/constants/event_form_strings.dart';
import '../../../../core/constants/place_search_strings.dart';
import '../../../../core/utils/date_formatter.dart';

class ScheduleFormTile extends StatelessWidget {
  const ScheduleFormTile({
    super.key,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.location,
    required this.capacity,
    required this.onDateChanged,
    required this.onStartTimeChanged,
    required this.onEndTimeChanged,
    required this.onLocationChanged,
    required this.onCapacityChanged,
    this.onRemove,
    this.hasGooglePlace = false,
    this.onFindGooglePlace,
    this.onUnlinkGooglePlace,
    this.errors = const {},
    this.enabled = true,
    this.readOnly = false,
    this.now,
  });

  final DateTime? date;
  final TimeOfDay? startTime;
  final TimeOfDay? endTime;
  final String location;
  final String capacity;
  final ValueChanged<DateTime> onDateChanged;
  final ValueChanged<TimeOfDay> onStartTimeChanged;
  final ValueChanged<TimeOfDay> onEndTimeChanged;
  final ValueChanged<String> onLocationChanged;
  final ValueChanged<String> onCapacityChanged;
  final VoidCallback? onRemove;
  final bool hasGooglePlace;
  final VoidCallback? onFindGooglePlace;
  final VoidCallback? onUnlinkGooglePlace;
  final Map<String, String> errors;
  final bool enabled;
  final bool readOnly;
  final DateTime Function()? now;

  DateTime _vietnamNow() =>
      (now ?? DateTime.now)().toUtc().add(DateFormatter.vietnamOffset);

  Future<void> _pickDate(BuildContext context) async {
    final vietnamNow = _vietnamNow();
    // Dùng ngày Việt Nam làm ranh giới lịch, kể cả khi thiết bị ở múi giờ khác.
    final today = DateTime.utc(
      vietnamNow.year,
      vietnamNow.month,
      vietnamNow.day,
    );
    final currentDate = date;
    final selected = await showDatePicker(
      context: context,
      currentDate: today,
      initialDate: currentDate == null || currentDate.isBefore(today)
          ? today
          : currentDate,
      firstDate: today,
      lastDate: DateTime(9999, 12, 31),
    );
    if (!context.mounted || selected == null) return;
    onDateChanged(DateTime.utc(selected.year, selected.month, selected.day));
  }

  Future<void> _pickTime(
    BuildContext context,
    TimeOfDay? time,
    ValueChanged<TimeOfDay> onChanged,
  ) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: time ?? TimeOfDay.fromDateTime(_vietnamNow()),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (context.mounted && selected != null) onChanged(selected);
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = date;
    final localizations = MaterialLocalizations.of(context);
    String? displayTime(TimeOfDay? time) => time == null
        ? null
        : localizations.formatTimeOfDay(time, alwaysUse24HourFormat: true);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (readOnly) ...[
              Text(
                EventFormStrings.readOnly,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
            ],
            if (errors[''] case final error?) ...[
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 12),
            ],
            _PickerField(
              label: EventFormFieldStrings.date,
              hint: EventFormFieldStrings.chooseDate,
              value: selectedDate == null
                  ? null
                  : DateFormatter.displayDate(selectedDate),
              icon: Icons.calendar_today_outlined,
              error: errors['date'],
              onTap: enabled ? () => _pickDate(context) : null,
            ),
            const SizedBox(height: 12),
            _PickerField(
              label: EventFormFieldStrings.startTime,
              hint: EventFormFieldStrings.chooseTime,
              value: displayTime(startTime),
              icon: Icons.schedule,
              error: errors['start_time'],
              onTap: enabled
                  ? () => _pickTime(context, startTime, onStartTimeChanged)
                  : null,
            ),
            const SizedBox(height: 12),
            _PickerField(
              label: EventFormFieldStrings.endTime,
              hint: EventFormFieldStrings.chooseTime,
              value: displayTime(endTime),
              icon: Icons.schedule,
              error: errors['end_time'],
              onTap: enabled
                  ? () => _pickTime(context, endTime, onEndTimeChanged)
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: location,
              enabled: enabled,
              decoration: InputDecoration(
                labelText: EventFormFieldStrings.location,
                hintText: EventFormFieldStrings.locationHint,
                errorText: errors['location'],
              ),
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              onChanged: onLocationChanged,
            ),
            if (hasGooglePlace)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  PlaceSearchStrings.linked,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            if (onFindGooglePlace != null)
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: enabled ? onFindGooglePlace : null,
                    icon: const Icon(Icons.place_outlined),
                    label: Text(
                      hasGooglePlace
                          ? PlaceSearchStrings.change
                          : PlaceSearchStrings.find,
                    ),
                  ),
                  if (hasGooglePlace)
                    TextButton(
                      onPressed: enabled ? onUnlinkGooglePlace : null,
                      child: const Text(PlaceSearchStrings.unlink),
                    ),
                ],
              ),
            if (errors['google_place_id'] case final error?)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: capacity,
              enabled: enabled,
              decoration: InputDecoration(
                labelText: EventFormFieldStrings.capacity,
                errorText: errors['capacity'],
              ),
              keyboardType: TextInputType.number,
              onChanged: onCapacityChanged,
            ),
            if (onRemove != null)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: enabled ? onRemove : null,
                  icon: const Icon(Icons.remove_circle_outline),
                  label: const Text(EventFormFieldStrings.removeDate),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.hint,
    required this.value,
    required this.icon,
    required this.error,
    required this.onTap,
  });

  final String label;
  final String hint;
  final String? value;
  final IconData icon;
  final String? error;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            floatingLabelBehavior: FloatingLabelBehavior.always,
            enabled: onTap != null,
            suffixIcon: Icon(icon),
            errorText: error,
          ),
          child: Text(
            value ?? hint,
            style: value == null
                ? TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

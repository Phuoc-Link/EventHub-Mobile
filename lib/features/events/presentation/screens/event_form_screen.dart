import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/event_form_strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/create_event_input.dart';
import '../../data/models/event_image.dart';
import '../providers/event_form_provider.dart';
import '../providers/my_events_provider.dart';
import '../widgets/image_picker_field.dart';
import '../widgets/schedule_form_tile.dart';
import 'my_events_screen.dart';

class EventFormScreen extends ConsumerStatefulWidget {
  const EventFormScreen({super.key, this.now, this.pickCover});

  final DateTime Function()? now;
  final Future<XFile?> Function()? pickCover;

  @override
  ConsumerState<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends ConsumerState<EventFormScreen> {
  static final _scheduleField = RegExp(
    r'^schedules\.(\d+)(?:\.(date|start_time|end_time|location|capacity))?$',
  );

  final _schedules = [_ScheduleDraft()];
  final _errors = <String, String>{};
  final _coverField = GlobalKey();
  final _titleField = GlobalKey();
  final _descriptionField = GlobalKey();
  final _scheduleHeading = GlobalKey();
  String _title = '';
  String _description = '';
  EventImage? _cover;
  bool _pickingCover = false;
  bool _confirmingExit = false;

  int? get _ownerId => ref.read(authProvider).user?.id;

  bool get _hasChanges =>
      _title.isNotEmpty ||
      _description.isNotEmpty ||
      _cover != null ||
      _schedules.length > 1 ||
      _schedules.single.hasChanges;

  @override
  Widget build(BuildContext context) {
    final ownerId = ref.watch(
      authProvider.select((session) => session.user?.id),
    );
    final submit = ref.watch(eventFormProvider(ownerId));
    final editing = !submit.isSubmitting;

    return PopScope(
      canPop: !_hasChanges && editing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && editing) _exit();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const BackButtonIcon(),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: editing ? _exit : null,
          ),
          title: const Text(AppStrings.createEvent),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ImagePickerField(
                  key: _coverField,
                  image: _cover,
                  error: _errors['image'],
                  enabled: editing,
                  pickImage: widget.pickCover,
                  onPickingChanged: (value) =>
                      setState(() => _pickingCover = value),
                  onChanged: (image) => _change('image', () => _cover = image),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: _titleField,
                  enabled: editing,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: EventFormStrings.title,
                    errorText: _errors['title'],
                    errorMaxLines: 3,
                  ),
                  onChanged: (value) => _change('title', () => _title = value),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: _descriptionField,
                  enabled: editing,
                  minLines: 3,
                  maxLines: 6,
                  decoration: InputDecoration(
                    labelText: EventFormStrings.description,
                    alignLabelWithHint: true,
                    errorText: _errors['description'],
                    errorMaxLines: 3,
                  ),
                  onChanged: (value) =>
                      _change('description', () => _description = value),
                ),
                const SizedBox(height: 16),
                Row(
                  key: _scheduleHeading,
                  children: [
                    Expanded(
                      child: Text(
                        EventFormStrings.schedule,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: editing && _schedules.length < 30
                          ? () => setState(() {
                              _errors.remove('schedules');
                              _schedules.add(_ScheduleDraft());
                            })
                          : null,
                      icon: const Icon(Icons.add),
                      label: const Text(EventFormStrings.addDate),
                    ),
                  ],
                ),
                if (_errors['schedules'] case final message?)
                  Text(
                    message,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                for (final (index, schedule) in _schedules.indexed)
                  _scheduleTile(index, schedule, editing: editing),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed:
                      editing && !_pickingCover && submit.retryAfterSeconds == 0
                      ? _submit
                      : null,
                  child: submit.isSubmitting
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          submit.retryAfterSeconds > 0
                              ? AppStrings.retryAfter(submit.retryAfterSeconds)
                              : AppStrings.createEvent,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _scheduleTile(
    int index,
    _ScheduleDraft schedule, {
    required bool editing,
  }) {
    final key = 'schedules.$index';
    return Padding(
      // Khóa theo thẻ để ô nhập giữ đúng giá trị khi bỏ một ngày phía trên.
      key: schedule.anchor,
      padding: const EdgeInsets.only(bottom: 12),
      child: ScheduleFormTile(
        date: schedule.date,
        startTime: schedule.start,
        endTime: schedule.end,
        location: schedule.location,
        capacity: schedule.capacity,
        enabled: editing,
        now: widget.now,
        errors: {
          '': ?_errors[key],
          for (final entry in _errors.entries)
            if (entry.key.startsWith('$key.'))
              entry.key.substring(key.length + 1): entry.value,
        },
        onDateChanged: (value) => _change('$key.date', () {
          schedule.date = value;
          _errors.remove('$key.start_time');
          // Đổi một ngày có thể gỡ lỗi trùng ngày ở thẻ khác.
          _errors.removeWhere(
            (_, message) => message == EventFormStrings.dateRepeated,
          );
        }),
        onStartTimeChanged: (value) => _change('$key.start_time', () {
          schedule.start = value;
          _errors.remove('$key.end_time');
        }),
        onEndTimeChanged: (value) =>
            _change('$key.end_time', () => schedule.end = value),
        onLocationChanged: (value) =>
            _change('$key.location', () => schedule.location = value),
        onCapacityChanged: (value) =>
            _change('$key.capacity', () => schedule.capacity = value),
        onRemove: _schedules.length > 1
            ? () => _removeSchedule(schedule)
            : null,
      ),
    );
  }

  void _change(String field, VoidCallback apply) {
    setState(() {
      apply();
      _errors.remove(field);
    });
  }

  Future<void> _removeSchedule(_ScheduleDraft schedule) async {
    if (!await _confirm(
          title: EventFormStrings.removeDateTitle,
          message: EventFormStrings.removeDateMessage,
          action: EventFormStrings.removeDateAction,
        ) ||
        !mounted) {
      return;
    }
    setState(() {
      _schedules.remove(schedule);
      // Backend dùng chỉ số mảng. Chỉ số cũ không còn trỏ đúng thẻ sau khi bỏ ngày.
      _errors.removeWhere(
        (key, _) => key == 'schedules' || key.startsWith('schedules.'),
      );
    });
  }

  Future<void> _exit() async {
    if (_confirmingExit || ref.read(eventFormProvider(_ownerId)).isSubmitting) {
      return;
    }
    if (_hasChanges) {
      _confirmingExit = true;
      final discard = await _confirm(
        title: EventFormStrings.discardedTitle,
        message: EventFormStrings.discardedMessage,
        action: EventFormStrings.discard,
      );
      _confirmingExit = false;
      if (!mounted || !discard) return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/manage');
    }
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text(EventFormStrings.continueEditing),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(action),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final title = _title.trim();
    final description = _description.trim();
    final now = (widget.now ?? DateTime.now)().toUtc();
    final dates = <String>{};
    final errors = <String, String>{
      if (title.runes.length < 3 || title.runes.length > 120)
        'title': EventFormStrings.titleLength,
      if (description.isEmpty)
        'description': EventFormStrings.descriptionRequired
      else if (description.runes.length > 3000)
        'description': EventFormStrings.descriptionLength,
    };
    for (final (index, schedule) in _schedules.indexed) {
      final fields = schedule.validate(now, dates);
      for (final entry in fields.entries) {
        errors['schedules.$index.${entry.key}'] = entry.value;
      }
    }
    setState(
      () => _errors
        ..clear()
        ..addAll(errors),
    );
    if (errors.isNotEmpty) {
      _showFirstFieldError();
      return;
    }

    final input = CreateEventInput(
      title: title,
      description: description,
      cover: _cover,
      schedules: _schedules.map((schedule) => schedule.toInput()).toList(),
    );
    try {
      final event = await ref
          .read(eventFormProvider(_ownerId).notifier)
          .create(input);
      if (!mounted || event == null) return;
      ToastHelper.show(
        context,
        EventFormStrings.created,
        type: ToastType.success,
      );
      context.go('/manage');
    } on NetworkException {
      if (mounted) await _showUncertainOutcome();
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.httpStatus == 0 ||
          error.httpStatus >= 500 ||
          error.code == 'INVALID_RESPONSE') {
        await _showUncertainOutcome();
      } else if (error.httpStatus == 422 && error.fieldErrors.isNotEmpty) {
        String? unmappedError;
        setState(() {
          for (final entry in error.fieldErrors.entries) {
            final key = entry.key;
            final message = entry.value.first;
            final schedule = _scheduleField.firstMatch(key);
            final index = schedule == null ? null : int.tryParse(schedule[1]!);
            if (const {
                  'title',
                  'description',
                  'image',
                  'schedules',
                }.contains(key) ||
                (index != null && index < _schedules.length)) {
              _errors[key] = message;
            } else {
              unmappedError ??= message;
            }
          }
        });
        _showFirstFieldError();
        if (unmappedError case final message?) {
          ToastHelper.show(context, message, type: ToastType.error);
        }
      } else if (error.httpStatus != 401) {
        ToastHelper.show(context, error.message, type: ToastType.error);
      }
    }
  }

  void _showFirstFieldError() {
    if (_errors.isEmpty) return;
    final field = _errors.keys.first;
    final schedule = _scheduleField.firstMatch(field);
    final anchor = switch (field) {
      'image' => _coverField,
      'title' => _titleField,
      'description' => _descriptionField,
      _ =>
        schedule == null
            ? _scheduleHeading
            : _schedules[int.parse(schedule[1]!)].anchor,
    };
    // Lỗi của buổi đầu có thể nằm ngoài màn hình khi người dùng bấm nút cuối form.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (anchor.currentContext case final target?) {
        unawaited(
          Scrollable.ensureVisible(
            target,
            duration: const Duration(milliseconds: 250),
          ),
        );
      }
    });
  }

  Future<void> _showUncertainOutcome() async {
    final check = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(EventFormStrings.uncertainTitle),
        content: const Text(EventFormStrings.uncertainMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(EventFormStrings.acknowledge),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(EventFormStrings.checkMyEvents),
          ),
        ],
      ),
    );
    if (!mounted || check != true) return;

    // Mở danh sách trên form để người dùng kiểm tra mà không phải bỏ bản nháp.
    if (ref.read(myEventsProvider.exists)) {
      unawaited(ref.read(myEventsProvider.notifier).refresh(supersede: true));
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const FractionallySizedBox(
        heightFactor: 0.8,
        child: SafeArea(top: false, child: MyEventsScreen()),
      ),
    );
  }
}

class _ScheduleDraft {
  final anchor = GlobalKey();
  DateTime? date;
  TimeOfDay? start;
  TimeOfDay? end;
  String location = '';
  String capacity = '';

  bool get hasChanges =>
      date != null ||
      start != null ||
      end != null ||
      location.isNotEmpty ||
      capacity.isNotEmpty;

  int? get parsedCapacity => int.tryParse(capacity.trim(), radix: 10);

  Map<String, String> validate(DateTime now, Set<String> dates) {
    final errors = <String, String>{};
    final vietnamNow = now.add(DateFormatter.vietnamOffset);
    final today = DateTime.utc(
      vietnamNow.year,
      vietnamNow.month,
      vietnamNow.day,
    );
    final day = date;
    String? apiDate;
    if (day == null) {
      errors['date'] = EventFormStrings.dateRequired;
    } else {
      final vietnamDay = DateTime.utc(day.year, day.month, day.day);
      apiDate = DateFormatter.formatApiDate(vietnamDay);
      if (vietnamDay.isBefore(today)) {
        errors['date'] = EventFormStrings.dateInPast;
      } else if (!dates.add(apiDate)) {
        errors['date'] = EventFormStrings.dateRepeated;
      }
    }

    final from = start;
    final to = end;
    if (from == null) {
      errors['start_time'] = EventFormStrings.startRequired;
    } else if (apiDate != null && !errors.containsKey('date')) {
      // Dữ liệu nhập là giờ Việt Nam, nên đổi sang UTC trước khi so với đồng hồ.
      if (!DateFormatter.scheduleStartUtc(
        apiDate,
        _apiTime(from),
      ).isAfter(now)) {
        errors['start_time'] = EventFormStrings.startInPast;
      }
    }
    if (to == null) {
      errors['end_time'] = EventFormStrings.endRequired;
    } else if (from != null && !to.isAfter(from)) {
      errors['end_time'] = EventFormStrings.endTooEarly;
    }

    final place = location.trim();
    if (place.isEmpty) {
      errors['location'] = EventFormStrings.locationRequired;
    } else if (place.runes.length > 200) {
      errors['location'] = EventFormStrings.locationLength;
    }
    final seats = parsedCapacity;
    if (seats == null || seats < 1 || seats > 1000) {
      errors['capacity'] = EventFormStrings.capacityRange;
    }
    return errors;
  }

  CreateScheduleInput toInput() => CreateScheduleInput(
    date: DateFormatter.formatApiDate(date!),
    startTime: _apiTime(start!),
    endTime: _apiTime(end!),
    location: location.trim(),
    capacity: parsedCapacity!,
  );

  static String _apiTime(TimeOfDay time) => DateFormatter.formatApiTime(
    DateTime.utc(2000, 1, 1, time.hour, time.minute),
  );
}

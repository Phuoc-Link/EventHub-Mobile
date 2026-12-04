import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/event_form_strings.dart';
import '../../../../core/constants/event_owner_strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../core/widgets/read_error_view.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/create_event_input.dart';
import '../../data/models/event_detail.dart';
import '../../data/models/event_image.dart';
import '../../data/models/place_suggestion.dart';
import '../../data/models/schedule_model.dart';
import '../../data/models/update_event_input.dart';
import '../providers/event_detail_provider.dart';
import '../providers/event_form_provider.dart';
import '../providers/my_events_provider.dart';
import '../widgets/image_picker_field.dart';
import '../widgets/place_search_sheet.dart';
import '../widgets/schedule_form_tile.dart';
import 'my_events_screen.dart';

class EventFormScreen extends ConsumerWidget {
  const EventFormScreen({super.key, this.eventId, this.now, this.pickCover});

  final int? eventId;
  final DateTime Function()? now;
  final Future<XFile?> Function()? pickCover;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = eventId;
    if (id == null) return _EventForm(now: now, pickCover: pickCover);

    final provider = eventEditDetailProvider(id);
    final result = ref.watch(provider);
    final ownerId = ref.watch(
      authProvider.select((session) => session.user?.id),
    );
    final event = result.hasError ? null : result.value;
    if (event != null && event.canEdit && event.creator.id == ownerId) {
      return _EventForm(
        key: ValueKey(id),
        initialEvent: event,
        now: now,
        pickCover: pickCover,
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () {
            if (event != null) ref.invalidate(eventDetailProvider(id));
            _backToDetail(context, id);
          },
        ),
        title: const Text(EventOwnerStrings.edit),
      ),
      body: Center(
        child: result.when(
          data: (_) => const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              EventFormStrings.editUnavailable,
              textAlign: TextAlign.center,
            ),
          ),
          loading: () => const CircularProgressIndicator(),
          error: (error, _) => ReadErrorView(
            error: error,
            onRetry: () => ref.invalidate(provider),
            onNotFound: () => _backToDetail(context, id),
          ),
        ),
      ),
    );
  }
}

void _backToDetail(BuildContext context, int eventId) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/events/$eventId');
  }
}

class _EventForm extends ConsumerStatefulWidget {
  const _EventForm({super.key, this.initialEvent, this.now, this.pickCover});

  final EventDetail? initialEvent;
  final DateTime Function()? now;
  final Future<XFile?> Function()? pickCover;

  @override
  ConsumerState<_EventForm> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends ConsumerState<_EventForm> {
  static final _scheduleField = RegExp(
    r'^schedules\.(\d+)(?:\.(id|date|start_time|end_time|location|google_place_id|capacity))?$',
  );

  final _schedules = [_ScheduleDraft()];
  final _errors = <String, String>{};
  var _coverField = GlobalKey();
  var _titleField = GlobalKey();
  var _descriptionField = GlobalKey();
  final _scheduleHeading = GlobalKey();
  EventDetail? _original;
  String _title = '';
  String _description = '';
  EventImage? _cover;
  bool _removeImage = false;
  bool _pickingCover = false;
  bool _confirmingExit = false;
  bool _reloading = false;
  String? _versionConflict;

  int? get _ownerId => ref.read(authProvider).user?.id;

  bool get _hasChanges {
    final original = _original;
    if (original == null) {
      return _title.isNotEmpty ||
          _description.isNotEmpty ||
          _cover != null ||
          _schedules.length > 1 ||
          _schedules.single.hasChanges;
    }
    return _title.trim() != original.title ||
        _description.trim() != original.description ||
        _cover != null ||
        _removeImage ||
        _schedulesChanged(original);
  }

  bool _schedulesChanged(EventDetail original) =>
      _schedules.length != original.schedules.length ||
      _schedules.indexed.any(
        (item) =>
            item.$2.source?.id != original.schedules[item.$1].id ||
            item.$2.hasChanges,
      );

  @override
  void initState() {
    super.initState();
    if (widget.initialEvent case final event?) _replaceDraft(event);
  }

  void _replaceDraft(EventDetail event) {
    _original = event;
    _title = event.title;
    _description = event.description;
    _cover = null;
    _removeImage = false;
    _versionConflict = null;
    _pickingCover = false;
    _schedules
      ..clear()
      ..addAll(event.schedules.map(_ScheduleDraft.fromExisting));
    _errors.clear();
    // Tạo lại ô nhập để dữ liệu mới thay thế chữ đang giữ trong TextFormField.
    _coverField = GlobalKey();
    _titleField = GlobalKey();
    _descriptionField = GlobalKey();
  }

  @override
  Widget build(BuildContext context) {
    final ownerId = ref.watch(
      authProvider.select((session) => session.user?.id),
    );
    final submit = ref.watch(eventFormProvider(ownerId));
    final busy = submit.isSubmitting || _reloading;
    final editing = !busy;
    final original = _original;
    final conflicted = _versionConflict != null;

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
          title: Text(
            original == null ? AppStrings.createEvent : EventOwnerStrings.edit,
          ),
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
                  existingUrl: _removeImage ? null : original?.imageUrl,
                  error: _errors['image'] ?? _errors['remove_image'],
                  enabled: editing,
                  pickImage: widget.pickCover,
                  onPickingChanged: (value) =>
                      setState(() => _pickingCover = value),
                  onChanged: (image) => _change('image', () {
                    _cover = image;
                    _removeImage = image == null && original?.imageUrl != null;
                    _errors.remove('remove_image');
                  }),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: _titleField,
                  enabled: editing,
                  initialValue: _title,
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
                  initialValue: _description,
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
                      editing &&
                          !_pickingCover &&
                          submit.retryAfterSeconds == 0 &&
                          (original == null || _hasChanges || conflicted)
                      ? conflicted
                            ? () => _showVersionConflict(_versionConflict!)
                            : _submit
                      : null,
                  child: busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          submit.retryAfterSeconds > 0
                              ? AppStrings.retryAfter(submit.retryAfterSeconds)
                              : conflicted
                              ? EventFormStrings.reloadLatest
                              : original == null
                              ? AppStrings.createEvent
                              : EventFormStrings.saveChanges,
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
        hasGooglePlace: schedule.googlePlaceId != null,
        capacity: schedule.capacity,
        enabled: editing && !schedule.readOnly,
        readOnly: schedule.readOnly,
        now: widget.now,
        errors: {
          '': ?(_errors[key] ?? _errors['$key.id']),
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
        onLocationChanged: (value) => _change('$key.location', () {
          schedule.location = value;
          _errors.remove('$key.google_place_id');
        }),
        onFindGooglePlace: schedule.readOnly
            ? null
            : () => _pickGooglePlace(schedule),
        onUnlinkGooglePlace: () => _change(
          '$key.google_place_id',
          () => schedule.selectGooglePlace(null),
        ),
        onCapacityChanged: (value) =>
            _change('$key.capacity', () => schedule.capacity = value),
        onRemove:
            _schedules.length > 1 &&
                !schedule.readOnly &&
                (schedule.source?.registeredCount ?? 0) == 0
            ? () => _removeSchedule(schedule)
            : null,
      ),
    );
  }

  Future<void> _pickGooglePlace(_ScheduleDraft schedule) async {
    FocusScope.of(context).unfocus();
    final selection = await showModalBottomSheet<PlaceSuggestion>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const PlaceSearchSheet(),
    );
    if (!mounted || selection == null) return;
    final index = _schedules.indexOf(schedule);
    if (index < 0 || schedule.readOnly) return;

    _change(
      'schedules.$index.google_place_id',
      () => schedule.selectGooglePlace(selection.placeId),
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
    if (_confirmingExit ||
        _reloading ||
        ref.read(eventFormProvider(_ownerId)).isSubmitting) {
      return;
    }
    if (_hasChanges) {
      _confirmingExit = true;
      final discard = await _confirm(
        title: _original == null
            ? EventFormStrings.discardedTitle
            : EventFormStrings.discardEditTitle,
        message: EventFormStrings.discardedMessage,
        action: EventFormStrings.discard,
      );
      _confirmingExit = false;
      if (!mounted || !discard) return;
    }
    if (_original case final event?) {
      _backToDetail(context, event.id);
    } else if (context.canPop()) {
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
    if (_original != null && !_hasChanges) return;

    FocusScope.of(context).unfocus();
    final title = _title.trim();
    final description = _description.trim();
    final now = (widget.now ?? DateTime.now)().toUtc();
    final original = _original;
    final schedulesChanged = original == null || _schedulesChanged(original);
    final dates = <String>{};
    final errors = <String, String>{
      if (title.runes.length < 3 || title.runes.length > 120)
        'title': EventFormStrings.titleLength,
      if (description.isEmpty)
        'description': EventFormStrings.descriptionRequired
      else if (description.runes.length > 3000)
        'description': EventFormStrings.descriptionLength,
      if (schedulesChanged && (_schedules.isEmpty || _schedules.length > 30))
        'schedules': EventFormStrings.scheduleCount,
    };
    if (schedulesChanged) {
      for (final (index, schedule) in _schedules.indexed) {
        final fields = schedule.validate(now, dates);
        for (final entry in fields.entries) {
          errors['schedules.$index.${entry.key}'] = entry.value;
        }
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

    final writer = ref.read(eventFormProvider(_ownerId).notifier);
    try {
      final event = original == null
          ? await writer.create(
              CreateEventInput(
                title: title,
                description: description,
                cover: _cover,
                schedules: _schedules
                    .map((schedule) => schedule.toInput())
                    .toList(),
              ),
            )
          : await writer.update(
              original.id,
              UpdateEventInput(
                version: original.version,
                title: title == original.title ? null : title,
                description: description == original.description
                    ? null
                    : description,
                cover: _cover,
                removeImage: _removeImage,
                schedules: schedulesChanged
                    ? [
                        for (final schedule in _schedules)
                          UpdateScheduleInput(
                            id: schedule.source?.id,
                            values: schedule.toInput(),
                            clearGooglePlace:
                                schedule.source?.googlePlaceId != null &&
                                schedule.googlePlaceId == null,
                          ),
                      ]
                    : null,
              ),
            );
      if (!mounted || event == null) return;
      ToastHelper.show(
        context,
        original == null ? EventFormStrings.created : EventFormStrings.saved,
        type: ToastType.success,
      );
      if (original == null) {
        context.go('/manage');
      } else {
        _backToDetail(context, original.id);
      }
    } on NetworkException catch (error) {
      if (!mounted) return;
      if (original == null) {
        await _showUncertainOutcome();
      } else {
        ToastHelper.show(context, error.message, type: ToastType.error);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      if (original != null && error.httpStatus == 409) {
        await _handleEditConflict(error);
      } else if (original != null && error.httpStatus == 404) {
        ref.invalidate(eventDetailProvider(original.id));
        _backToDetail(context, original.id);
      } else if (original == null &&
          (error.httpStatus == 0 ||
              error.httpStatus >= 500 ||
              error.code == 'INVALID_RESPONSE')) {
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
                  'remove_image',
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

  Future<void> _handleEditConflict(ApiException error) async {
    switch (error.code) {
      case 'EVENT_VERSION_CONFLICT':
        await _showVersionConflict(error.message);
      case 'EVENT_CANCELLED':
      case 'EVENT_LOCKED':
        final id = _original!.id;
        ref.invalidate(eventDetailProvider(id));
        await _showClosedEdit(error.message);
      case 'SCHEDULE_NOT_EDITABLE':
      case 'SCHEDULE_ALREADY_STARTED':
        ToastHelper.show(context, error.message, type: ToastType.warning);
        await _reloadEdit(discardDraft: false);
      case 'CAPACITY_BELOW_ACTIVE_REGISTRATIONS':
        final reduced = _schedules.indexed.where((row) {
          final schedule = row.$2;
          final original = schedule.source;
          final capacity = schedule.parsedCapacity;
          return original != null &&
              capacity != null &&
              capacity < original.capacity;
        }).toList();
        if (reduced.length == 1) {
          setState(
            () => _errors['schedules.${reduced.single.$1}.capacity'] =
                error.message,
          );
          _showFirstFieldError();
        } else {
          ToastHelper.show(context, error.message, type: ToastType.warning);
        }
      case 'SCHEDULE_HAS_ACTIVE_REGISTRATIONS':
        final remainingIds = _schedules
            .map((schedule) => schedule.source?.id)
            .toSet();
        final removed = _original!.schedules
            .where((schedule) => !remainingIds.contains(schedule.id))
            .toList();
        if (removed.length == 1) {
          setState(() => _errors['schedules'] = error.message);
          await _reloadEdit(
            discardDraft: false,
            rejectedRemoval: (
              scheduleId: removed.single.id,
              message: error.message,
            ),
          );
        } else {
          ToastHelper.show(context, error.message, type: ToastType.warning);
        }
      default:
        ToastHelper.show(context, error.message, type: ToastType.warning);
    }
  }

  Future<void> _showVersionConflict(String message) async {
    setState(() => _versionConflict = message);
    final requested = await _confirm(
      title: EventFormStrings.versionConflict,
      message: '$message\n\n${EventFormStrings.reloadDiscardsDraft}',
      action: EventFormStrings.reloadLatest,
    );
    if (mounted && requested) await _reloadEdit(discardDraft: true);
  }

  Future<void> _showClosedEdit(String message) async {
    final id = _original!.id;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text(EventFormStrings.locked),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(EventFormStrings.backToDetail),
          ),
        ],
      ),
    );
    if (mounted) _backToDetail(context, id);
  }

  Future<void> _reloadEdit({
    required bool discardDraft,
    ({int scheduleId, String message})? rejectedRemoval,
  }) async {
    if (_reloading) return;
    final original = _original!;
    final writer = ref.read(eventFormProvider(_ownerId).notifier);
    setState(() => _reloading = true);
    final EventDetail latest;
    try {
      latest = await writer.refreshDetail(original.id);
    } on ApiException catch (error) {
      if (!mounted || error.httpStatus == 401) return;
      if (error.httpStatus == 404) {
        _backToDetail(context, original.id);
      } else {
        ToastHelper.show(context, error.message, type: ToastType.error);
      }
      return;
    } on NetworkException catch (error) {
      if (mounted) {
        ToastHelper.show(context, error.message, type: ToastType.error);
      }
      return;
    } finally {
      if (mounted) setState(() => _reloading = false);
    }
    if (!mounted) return;

    if (!latest.canEdit || latest.creator.id != _ownerId) {
      await _showClosedEdit(EventFormStrings.editUnavailable);
    } else if (discardDraft) {
      setState(() => _replaceDraft(latest));
    } else if (latest.version != original.version) {
      await _showVersionConflict(EventFormStrings.versionChangedWhileEditing);
    } else {
      _updateSchedulePermissions(latest, rejectedRemoval: rejectedRemoval);
    }
  }

  void _updateSchedulePermissions(
    EventDetail latest, {
    ({int scheduleId, String message})? rejectedRemoval,
  }) {
    final drafts = {
      for (final schedule in _schedules)
        if (schedule.source case final source?) source.id: schedule,
    };
    final newSchedules = _schedules
        .where((schedule) => schedule.source == null)
        .toList();
    setState(() {
      _original = latest;
      _schedules.clear();
      // Dùng dữ liệu mới nhất cho buổi vừa bị khóa hoặc bị từ chối xóa.
      for (final schedule in latest.schedules) {
        if (_ScheduleDraft.isReadOnly(schedule) ||
            schedule.id == rejectedRemoval?.scheduleId) {
          _schedules.add(_ScheduleDraft.fromExisting(schedule));
        } else if (drafts[schedule.id] case final draft?) {
          _schedules.add(draft..source = schedule);
        }
      }
      _schedules.addAll(newSchedules);
      _errors.clear();
      if (rejectedRemoval != null) {
        final index = _schedules.indexWhere(
          (item) => item.source?.id == rejectedRemoval.scheduleId,
        );
        if (index >= 0) _errors['schedules.$index'] = rejectedRemoval.message;
      }
    });
    _showFirstFieldError();
  }

  void _showFirstFieldError() {
    if (_errors.isEmpty) return;
    final field = _errors.keys.first;
    final schedule = _scheduleField.firstMatch(field);
    final anchor = switch (field) {
      'image' || 'remove_image' => _coverField,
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
  _ScheduleDraft();

  _ScheduleDraft.fromExisting(ScheduleModel schedule)
    : source = schedule,
      date = DateFormatter.parseApiDate(schedule.date),
      start = TimeOfDay.fromDateTime(
        DateFormatter.parseApiTime(schedule.startTime),
      ),
      end = TimeOfDay.fromDateTime(
        DateFormatter.parseApiTime(schedule.endTime),
      ),
      location = schedule.location,
      capacity = schedule.capacity.toString();

  final anchor = GlobalKey();
  ScheduleModel? source;
  DateTime? date;
  TimeOfDay? start;
  TimeOfDay? end;
  String location = '';
  String capacity = '';
  bool _changedGooglePlace = false;
  String? _selectedGooglePlace;

  String? get googlePlaceId {
    if (_changedGooglePlace) return _selectedGooglePlace;
    final original = source;
    // Nếu sửa địa chỉ cũ, cần chọn lại nơi chỉ đường để hai giá trị khớp nhau.
    if (original != null && location.trim() == original.location.trim()) {
      return original.googlePlaceId;
    }
    return null;
  }

  void selectGooglePlace(String? placeId) {
    _changedGooglePlace = true;
    _selectedGooglePlace = placeId;
  }

  bool get hasChanges {
    final original = source;
    if (original == null) {
      return date != null ||
          start != null ||
          end != null ||
          location.isNotEmpty ||
          googlePlaceId != null ||
          capacity.isNotEmpty;
    }
    return date == null ||
        DateFormatter.formatApiDate(date!) != original.date ||
        start == null ||
        _apiTime(start!, original.startTime) != original.startTime ||
        end == null ||
        _apiTime(end!, original.endTime) != original.endTime ||
        location.trim() != original.location.trim() ||
        googlePlaceId != original.googlePlaceId ||
        parsedCapacity != original.capacity;
  }

  bool get readOnly => source != null && isReadOnly(source!);

  static bool isReadOnly(ScheduleModel schedule) =>
      schedule.status != ScheduleStatus.open &&
      schedule.status != ScheduleStatus.full;

  int? get parsedCapacity => int.tryParse(capacity.trim(), radix: 10);

  Map<String, String> validate(DateTime now, Set<String> dates) {
    final errors = <String, String>{};
    // Buổi giữ nguyên có thể đã bắt đầu sau khi mở form. Server sẽ xét trạng thái lúc lưu.
    final validateTiming = !readOnly && (source == null || hasChanges);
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
      if (validateTiming && vietnamDay.isBefore(today)) {
        errors['date'] = EventFormStrings.dateInPast;
      } else if (!dates.add(apiDate)) {
        errors['date'] = EventFormStrings.dateRepeated;
      }
    }

    if (readOnly) return errors;

    final from = start;
    final to = end;
    if (from == null) {
      errors['start_time'] = EventFormStrings.startRequired;
    } else if (apiDate != null &&
        !errors.containsKey('date') &&
        validateTiming) {
      // Dữ liệu nhập là giờ Việt Nam, nên đổi sang UTC trước khi so với đồng hồ.
      if (!DateFormatter.scheduleStartUtc(
        apiDate,
        _apiTime(from, source?.startTime),
      ).isAfter(now)) {
        errors['start_time'] = EventFormStrings.startInPast;
      }
    }
    if (to == null) {
      errors['end_time'] = EventFormStrings.endRequired;
    } else if (from != null &&
        !DateFormatter.parseApiTime(_apiTime(to, source?.endTime)).isAfter(
          DateFormatter.parseApiTime(_apiTime(from, source?.startTime)),
        )) {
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

  CreateScheduleInput toInput() {
    final original = source;
    // Dữ liệu cũ có thể có giây khác 00 hoặc địa điểm đã lưu nguyên văn.
    if (original != null && readOnly) {
      return CreateScheduleInput(
        date: original.date,
        startTime: original.startTime,
        endTime: original.endTime,
        location: original.location,
        googlePlaceId: original.googlePlaceId,
        capacity: original.capacity,
      );
    }
    return CreateScheduleInput(
      date: DateFormatter.formatApiDate(date!),
      startTime: _apiTime(start!, original?.startTime),
      endTime: _apiTime(end!, original?.endTime),
      location: original != null && location.trim() == original.location.trim()
          ? original.location
          : location.trim(),
      googlePlaceId: googlePlaceId,
      capacity: parsedCapacity!,
    );
  }

  static String _apiTime(TimeOfDay time, String? original) {
    if (original != null &&
        time == TimeOfDay.fromDateTime(DateFormatter.parseApiTime(original))) {
      return original;
    }
    return DateFormatter.formatApiTime(
      DateTime.utc(2000, 1, 1, time.hour, time.minute),
    );
  }
}

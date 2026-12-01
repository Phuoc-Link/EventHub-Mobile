import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/profile_strings.dart';
import '../../../../core/models/upload_image.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../core/widgets/avatar_picker_field.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/widgets/auth_form_layout.dart';
import '../../../auth/presentation/widgets/auth_validators.dart';
import '../../data/models/update_profile_input.dart';
import '../providers/profile_actions_provider.dart';

class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key, this.pickImage});

  final Future<XFile?> Function()? pickImage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider.select((state) => state.user));
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text(ProfileStrings.edit)),
        body: const Center(child: Text(ProfileStrings.signInToView)),
      );
    }
    return _ProfileForm(
      key: ValueKey(user.id),
      user: user,
      pickImage: pickImage,
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({super.key, required this.user, this.pickImage});

  final UserModel user;
  final Future<XFile?> Function()? pickImage;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  static const _fields = {'full_name', 'address', 'avatar', 'remove_avatar'};

  final _form = GlobalKey<FormState>();
  late final _original = widget.user;
  late final _fullName = TextEditingController(text: _original.fullName);
  late final _address = TextEditingController(text: _original.address ?? '');
  final _errors = <String, String>{};
  String? _formError;
  UploadImage? _avatar;
  bool _removeAvatar = false;
  bool _isPicking = false;
  bool _confirmingExit = false;

  UpdateProfileInput get _change {
    final fullName = _fullName.text.trim();
    final address = _address.text.trim();
    return UpdateProfileInput(
      fullName: fullName == _original.fullName.trim() ? null : fullName,
      // Ô trống chỉ xóa địa chỉ khi người dùng đã bỏ giá trị đang lưu.
      updateAddress: address != (_original.address?.trim() ?? ''),
      address: address.isEmpty ? null : address,
      avatar: _avatar,
      removeAvatar: _removeAvatar,
    );
  }

  static bool _hasChanges(UpdateProfileInput change) =>
      change.fullName != null ||
      change.updateAddress ||
      change.avatar != null ||
      change.removeAvatar;

  @override
  void dispose() {
    _fullName.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileActionsProvider);
    final locked = state.isSubmitting || _isPicking;
    final changed = _hasChanges(_change);
    final retrySeconds = state.retryAfterSeconds;
    final error = retrySeconds > 0
        ? AppStrings.retryAfter(retrySeconds)
        : _formError;

    return PopScope(
      canPop: !locked && !changed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _tryLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: AppStrings.goBack,
            icon: const BackButtonIcon(),
            onPressed: locked ? null : _tryLeave,
          ),
          title: const Text(ProfileStrings.edit),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Form(
              key: _form,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AvatarPickerField(
                    image: _avatar,
                    existingUrl: _removeAvatar ? null : _original.avatarUrl,
                    error: _errors['avatar'] ?? _errors['remove_avatar'],
                    enabled: !state.isSubmitting,
                    pickImage: widget.pickImage,
                    onPickingChanged: (picking) =>
                        setState(() => _isPicking = picking),
                    onChanged: (image) {
                      setState(() {
                        _avatar = image;
                        _removeAvatar =
                            image == null && _original.avatarUrl != null;
                        _errors.remove('avatar');
                        _errors.remove('remove_avatar');
                        _formError = null;
                      });
                    },
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _fullName,
                    enabled: !locked,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    validator: AuthValidators.fullName,
                    onChanged: (_) => _fieldEdited('full_name'),
                    decoration: InputDecoration(
                      labelText: AppStrings.fullName,
                      errorText: _errors['full_name'],
                      errorMaxLines: 3,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _address,
                    enabled: !locked,
                    keyboardType: TextInputType.streetAddress,
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 2,
                    validator: (value) =>
                        (value?.trim().runes.length ?? 0) > 255
                        ? ProfileStrings.addressLength
                        : null,
                    onChanged: (_) => _fieldEdited('address'),
                    decoration: InputDecoration(
                      labelText: AppStrings.profileAddress,
                      errorText: _errors['address'],
                      errorMaxLines: 3,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (error != null)
                    AuthFormNotice(error, isError: retrySeconds == 0),
                  AuthSubmitButton(
                    label: ProfileStrings.save,
                    busyLabel: ProfileStrings.saving,
                    submitting: state.isSubmitting,
                    onPressed: changed && !locked && retrySeconds == 0
                        ? _submit
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _fieldEdited(String field) {
    setState(() {
      _errors.remove(field);
      _formError = null;
    });
  }

  Future<void> _submit() async {
    final state = ref.read(profileActionsProvider);
    final change = _change;
    if (_isPicking ||
        state.isSubmitting ||
        state.retryAfterSeconds > 0 ||
        !_hasChanges(change)) {
      return;
    }

    setState(() {
      _errors.clear();
      _formError = null;
    });
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    try {
      final saved = await ref
          .read(profileActionsProvider.notifier)
          .update(change);
      if (!mounted || saved == null) return;
      ToastHelper.show(context, ProfileStrings.saved, type: ToastType.success);
      _leave();
    } on ApiException catch (error) {
      if (!mounted || error.httpStatus == 401) return;
      _showApiError(error);
    } on NetworkException catch (error) {
      if (mounted) setState(() => _formError = error.message);
    }
  }

  void _showApiError(ApiException error) {
    if (error.httpStatus == 403) {
      ToastHelper.show(context, error.message, type: ToastType.error);
      return;
    }
    setState(() {
      if (error.httpStatus == 413 && _avatar != null) {
        _errors['avatar'] = AppStrings.fileTooLarge;
      } else if (error.httpStatus == 422) {
        for (final entry in error.fieldErrors.entries) {
          if (_fields.contains(entry.key) && entry.value.isNotEmpty) {
            _errors[entry.key] = entry.value.first;
          }
        }
        if (_errors.isEmpty ||
            !error.fieldErrors.keys.every(_fields.contains)) {
          _formError = error.message;
        }
      } else if (error.httpStatus != 429 || (error.retryAfter ?? 0) <= 0) {
        _formError = error.message;
      }
    });
  }

  Future<void> _tryLeave() async {
    if (_confirmingExit ||
        _isPicking ||
        ref.read(profileActionsProvider).isSubmitting) {
      return;
    }
    if (_hasChanges(_change)) {
      _confirmingExit = true;
      final discard = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text(ProfileStrings.discardTitle),
          content: const Text(ProfileStrings.discardMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(ProfileStrings.continueEditing),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(ProfileStrings.discard),
            ),
          ],
        ),
      );
      _confirmingExit = false;
      if (!mounted || discard != true) return;
    }
    _leave();
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/profile');
    }
  }
}

import 'dart:convert';

import '../../../../core/constants/app_strings.dart';

abstract final class AuthValidators {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+$');

  static String? email(String? input) {
    final value = input?.trim() ?? '';
    if (value.isEmpty) return AppStrings.enterEmail;
    if (value.runes.length > 254) return AppStrings.emailLength;
    // Chỉ kiểm tra dạng cơ bản ở app. API xác thực địa chỉ theo RFC.
    return _emailPattern.hasMatch(value) ? null : AppStrings.invalidEmail;
  }

  static String? fullName(String? input) {
    final value = input?.trim() ?? '';
    if (value.isEmpty) return AppStrings.enterFullName;
    final length = value.runes.length;
    return length < 2 || length > 100 ? AppStrings.fullNameLength : null;
  }

  static String? password(String? input, {bool newAccount = false}) {
    final value = input ?? '';
    if (value.isEmpty) return AppStrings.enterPassword;
    if (newAccount && value.runes.length < 8) {
      return AppStrings.passwordTooShort;
    }
    if (utf8.encode(value).length > 72) return AppStrings.passwordTooLong;
    return value.contains('\u0000') ? AppStrings.invalidPassword : null;
  }

  static String? confirmation(String? input, String password) {
    if (input == null || input.isEmpty) return AppStrings.confirmPassword;
    return input == password ? null : AppStrings.passwordMismatch;
  }
}

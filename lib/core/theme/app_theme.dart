import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static final light = _build(
    brightness: Brightness.light,
    background: const Color(0xfffaf9fd),
    panel: Colors.white,
    text: const Color(0xff251f36),
    muted: const Color(0xff665f76),
    border: const Color(0xffe6e0ee),
    primary: const Color(0xff603bc6),
    onPrimary: Colors.white,
    softPurple: const Color(0xffefe9ff),
    feedback: const FeedbackColors(
      success: Color(0xff1b7f4b),
      warning: Color(0xffa15c00),
      error: Color(0xffb3261e),
      info: Color(0xff603bc6),
    ),
  );

  static final dark = _build(
    brightness: Brightness.dark,
    background: const Color(0xff1e192b),
    panel: const Color(0xff282136),
    text: const Color(0xfffbf4ff),
    muted: const Color(0xffcebfdb),
    border: const Color(0xff443950),
    primary: const Color(0xffcbb6ff),
    onPrimary: const Color(0xff23183a),
    softPurple: const Color(0xff3b2d54),
    feedback: const FeedbackColors(
      success: Color(0xff7fd6a0),
      warning: Color(0xfff5c26b),
      error: Color(0xfff2b8b5),
      info: Color(0xffcbb6ff),
    ),
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color panel,
    required Color text,
    required Color muted,
    required Color border,
    required Color primary,
    required Color onPrimary,
    required Color softPurple,
    required FeedbackColors feedback,
  }) {
    // Gán màu trực tiếp để các vai trò giữ đúng bảng màu ở cả hai chế độ.
    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: softPurple,
      onPrimaryContainer: primary,
      secondary: primary,
      onSecondary: onPrimary,
      secondaryContainer: softPurple,
      onSecondaryContainer: primary,
      tertiary: feedback.success,
      onTertiary: onPrimary,
      error: feedback.error,
      onError: onPrimary,
      errorContainer: panel,
      onErrorContainer: feedback.error,
      surface: panel,
      onSurface: text,
      onSurfaceVariant: muted,
      surfaceBright: panel,
      surfaceDim: background,
      surfaceContainerLowest: background,
      surfaceContainerLow: panel,
      surfaceContainer: panel,
      surfaceContainerHigh: panel,
      surfaceContainerHighest: softPurple,
      outline: border,
      outlineVariant: border,
      surfaceTint: primary,
    );
    final rounding = BorderRadius.circular(12);
    final shape = RoundedRectangleBorder(borderRadius: rounding);
    final fieldBorder = OutlineInputBorder(
      borderRadius: rounding,
      borderSide: BorderSide(color: border),
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'Roboto',
      scaffoldBackgroundColor: background,
      extensions: <ThemeExtension<dynamic>>[feedback],
      appBarTheme: AppBarThemeData(
        backgroundColor: panel,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: panel,
        surfaceTintColor: Colors.transparent,
        indicatorColor: softPurple,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: panel,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dividerTheme: DividerThemeData(color: border),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: shape,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: shape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: shape,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: panel,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: feedback.error),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: feedback.error, width: 2),
        ),
        labelStyle: TextStyle(color: muted),
        errorMaxLines: 3,
        suffixIconConstraints: const BoxConstraints(
          minWidth: 48,
          minHeight: 48,
        ),
      ),
    );
    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        bodySmall: base.textTheme.bodySmall?.copyWith(
          fontSize: 13,
          color: muted,
        ),
      ),
    );
  }
}

@immutable
class FeedbackColors extends ThemeExtension<FeedbackColors> {
  const FeedbackColors({
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
  });

  final Color success;
  final Color warning;
  final Color error;
  final Color info;

  @override
  FeedbackColors copyWith({
    Color? success,
    Color? warning,
    Color? error,
    Color? info,
  }) => FeedbackColors(
    success: success ?? this.success,
    warning: warning ?? this.warning,
    error: error ?? this.error,
    info: info ?? this.info,
  );

  @override
  FeedbackColors lerp(covariant FeedbackColors? other, double t) {
    if (other == null) return this;
    return FeedbackColors(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      info: Color.lerp(info, other.info, t)!,
    );
  }
}

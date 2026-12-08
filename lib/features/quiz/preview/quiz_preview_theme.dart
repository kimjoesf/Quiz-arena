// Adapted from the complete project for the isolated Member 2 UI preview.
import 'package:flutter/material.dart';

// Extra colours used by the quiz UI.
@immutable
class QuizColors extends ThemeExtension<QuizColors> {
  const QuizColors({
    required this.success,
    required this.onSuccess,
    required this.warning,
  });

  final Color success;
  final Color onSuccess;
  final Color warning;

  @override
  QuizColors copyWith({Color? success, Color? onSuccess, Color? warning}) =>
      QuizColors(
        success: success ?? this.success,
        onSuccess: onSuccess ?? this.onSuccess,
        warning: warning ?? this.warning,
      );

  @override
  QuizColors lerp(QuizColors? other, double t) => other == null
      ? this
      : QuizColors(
          success: Color.lerp(success, other.success, t)!,
          onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
          warning: Color.lerp(warning, other.warning, t)!,
        );
}

// Shared spacing values used for normal gaps and padding.
@immutable
class AppSpacing extends ThemeExtension<AppSpacing> {
  const AppSpacing();

  final double xs = 4;
  final double sm = 8;
  final double md = 16;
  final double lg = 24;
  final double xl = 32;
  final double radius = 16;
  final double maxContentWidth = 560;
  final double maxWideWidth = 1100;

  @override
  AppSpacing copyWith() => this;

  @override
  AppSpacing lerp(AppSpacing? other, double t) => this;
}

extension ThemeContext on BuildContext {
  ThemeData get theme => Theme.of(this);
  TextTheme get text => Theme.of(this).textTheme;
  ColorScheme get colors => Theme.of(this).colorScheme;
  QuizColors get quizColors => Theme.of(this).extension<QuizColors>()!;
  AppSpacing get spacing => Theme.of(this).extension<AppSpacing>()!;

  // Tablet or landscape phone: wide layouts are used.
  bool get isWide {
    final size = MediaQuery.sizeOf(this);
    return size.width >= 700 || size.width > size.height;
  }
}

// Light and dark Material 3 themes for the app.
class QuizPreviewTheme {
  static const _spacing = AppSpacing();

  static final light = _build(
    const ColorScheme.light(
      primary: Color(0xFF2F6FE4),
      onPrimary: Colors.white,
      secondary: Color(0xFF0E8FC0),
      onSecondary: Colors.white,
      error: Color(0xFFD64557),
      onError: Colors.white,
      surface: Colors.white,
      onSurface: Color(0xFF0B1B3A),
      onSurfaceVariant: Color(0xFF55637A),
      surfaceContainerLowest: Color(0xFFF5F7FC),
      surfaceContainerLow: Color(0xFFF5F7FC),
      surfaceContainer: Color(0xFFEFF3FB),
      surfaceContainerHigh: Color(0xFFE8EEF9),
      outline: Color(0xFFB7C2D6),
      outlineVariant: Color(0xFFDCE3F0),
    ),
    const QuizColors(
      success: Color(0xFF16A06B),
      onSuccess: Colors.white,
      warning: Color(0xFFC98A12),
    ),
  );

  static final dark = _build(
    const ColorScheme.dark(
      primary: Color(0xFF3987FF),
      onPrimary: Colors.white,
      secondary: Color(0xFF55C7F5),
      onSecondary: Color(0xFF05202D),
      error: Color(0xFFF16B78),
      onError: Color(0xFF2A0509),
      surface: Color(0xFF111827),
      onSurface: Color(0xFFF5F7FC),
      onSurfaceVariant: Color(0xFF9AA8BC),
      surfaceContainerLowest: Color(0xFF090D16),
      surfaceContainerLow: Color(0xFF0D1220),
      surfaceContainer: Color(0xFF111827),
      surfaceContainerHigh: Color(0xFF192337),
      outline: Color(0xFF3A4963),
      outlineVariant: Color(0xFF263247),
    ),
    const QuizColors(
      success: Color(0xFF28C98B),
      onSuccess: Color(0xFF042417),
      warning: Color(0xFFF2B84B),
    ),
  );

  static ThemeData _build(ColorScheme scheme, QuizColors quizColors) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(_spacing.radius),
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    return base.copyWith(
      scaffoldBackgroundColor: scheme.surfaceContainerLowest,
      extensions: [quizColors, _spacing],
      textTheme: base.textTheme.copyWith(
        displayLarge: base.textTheme.displayLarge?.copyWith(
          fontWeight: FontWeight.w800,
        ),
        displayMedium: base.textTheme.displayMedium?.copyWith(
          fontWeight: FontWeight.w800,
        ),
        displaySmall: base.textTheme.displaySmall?.copyWith(
          fontWeight: FontWeight.w800,
        ),
        headlineMedium: base.textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        labelLarge: base.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_spacing.radius),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: shape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: shape,
          side: BorderSide(color: scheme.outline),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_spacing.radius),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_spacing.radius),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primary.withValues(alpha: 0.18),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primary.withValues(alpha: 0.18),
      ),
      chipTheme: ChipThemeData(
        shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: shape,
      ),
    );
  }
}

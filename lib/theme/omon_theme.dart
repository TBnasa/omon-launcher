import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Monochrome brutalist theme definition for Omon Launcher.
/// Uses strict 90-degree edges, pure black/white surfaces, and monospace type.
class OmonTheme {
  OmonTheme._();

  static const double borderWidth = 1.5;
  static const double thinBorderWidth = 1.0;

  /// Uppercases [text] while preserving Turkish dotted `İ` and dotless `I`.
  static String upper(String text, {bool turkish = false}) {
    if (!turkish) return text.toUpperCase();
    return text.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
  }

  static ThemeData build({required Brightness brightness}) {
    final isDark = brightness == Brightness.dark;

    final colorScheme = isDark
        ? const ColorScheme(
            brightness: Brightness.dark,
            primary: Color(0xFFFFFFFF),
            onPrimary: Color(0xFF000000),
            primaryContainer: Color(0xFFFFFFFF),
            onPrimaryContainer: Color(0xFF000000),
            secondary: Color(0xFFD4D4D4),
            onSecondary: Color(0xFF000000),
            secondaryContainer: Color(0xFF0A0A0A),
            onSecondaryContainer: Color(0xFFFFFFFF),
            tertiary: Color(0xFFA0A0A0),
            onTertiary: Color(0xFF000000),
            error: Color(0xFFFF453A),
            onError: Color(0xFF000000),
            surface: Color(0xFF000000),
            onSurface: Color(0xFFFFFFFF),
            onSurfaceVariant: Color(0xFFA0A0A0),
            surfaceContainerLowest: Color(0xFF000000),
            surfaceContainerLow: Color(0xFF000000),
            surfaceContainer: Color(0xFF000000),
            surfaceContainerHigh: Color(0xFF0A0A0A),
            surfaceContainerHighest: Color(0xFF0A0A0A),
            outline: Color(0xFF3A3A3A),
            outlineVariant: Color(0xFF1F1F1F),
            inverseSurface: Color(0xFFFFFFFF),
            onInverseSurface: Color(0xFF000000),
            inversePrimary: Color(0xFF000000),
            shadow: Color(0xFF000000),
            scrim: Color(0xFF000000),
          )
        : const ColorScheme(
            brightness: Brightness.light,
            primary: Color(0xFF000000),
            onPrimary: Color(0xFFFFFFFF),
            primaryContainer: Color(0xFF000000),
            onPrimaryContainer: Color(0xFFFFFFFF),
            secondary: Color(0xFF262626),
            onSecondary: Color(0xFFFFFFFF),
            secondaryContainer: Color(0xFFEBEBEB),
            onSecondaryContainer: Color(0xFF000000),
            tertiary: Color(0xFF525252),
            onTertiary: Color(0xFFFFFFFF),
            error: Color(0xFFCC0000),
            onError: Color(0xFFFFFFFF),
            surface: Color(0xFFFFFFFF),
            onSurface: Color(0xFF000000),
            onSurfaceVariant: Color(0xFF525252),
            surfaceContainerLowest: Color(0xFFFFFFFF),
            surfaceContainerLow: Color(0xFFF2F2F2),
            surfaceContainer: Color(0xFFEAEAEA),
            surfaceContainerHigh: Color(0xFFE0E0E0),
            surfaceContainerHighest: Color(0xFFD4D4D4),
            outline: Color(0xFFB8B8B8),
            outlineVariant: Color(0xFFD8D8D8),
            inverseSurface: Color(0xFF000000),
            onInverseSurface: Color(0xFFFFFFFF),
            inversePrimary: Color(0xFFFFFFFF),
            shadow: Color(0xFF000000),
            scrim: Color(0xFF000000),
          );

    const sharpShape = RoundedRectangleBorder(borderRadius: BorderRadius.zero);

    final textTheme = TextTheme(
      displaySmall: TextStyle(
        fontFamily: 'monospace',
        fontSize: 34,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        height: 1.08,
        color: colorScheme.onSurface,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      ),
      headlineMedium: TextStyle(
        fontFamily: 'monospace',
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
        height: 1.18,
        color: colorScheme.onSurface,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      ),
      titleLarge: TextStyle(
        fontFamily: 'monospace',
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: colorScheme.onSurface,
      ),
      titleMedium: TextStyle(
        fontFamily: 'monospace',
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
        color: colorScheme.onSurface,
      ),
      bodyLarge: TextStyle(
        fontFamily: 'monospace',
        fontSize: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.2,
        color: colorScheme.onSurface,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'monospace',
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.38,
        color: colorScheme.onSurface,
      ),
      bodySmall: TextStyle(
        fontFamily: 'monospace',
        fontSize: 11.5,
        fontWeight: FontWeight.w400,
        height: 1.35,
        color: colorScheme.onSurfaceVariant,
      ),
      labelLarge: TextStyle(
        fontFamily: 'monospace',
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: colorScheme.onSurface,
      ),
      labelMedium: TextStyle(
        fontFamily: 'monospace',
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
        color: colorScheme.onSurface,
      ),
      labelSmall: TextStyle(
        fontFamily: 'monospace',
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: colorScheme.onSurfaceVariant,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'monospace',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      canvasColor: colorScheme.surface,
      splashFactory: NoSplash.splashFactory,
      highlightColor: colorScheme.onSurface.withValues(alpha: 0.14),
      hoverColor: colorScheme.onSurface.withValues(alpha: 0.08),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          systemNavigationBarIconBrightness: isDark
              ? Brightness.light
              : Brightness.dark,
        ),
        titleTextStyle: textTheme.titleLarge,
        shape: Border(
          bottom: BorderSide(
            color: colorScheme.onSurface,
            width: borderWidth,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: sharpShape,
        showDragHandle: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: colorScheme.onSurface, width: borderWidth),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: TextStyle(
          fontFamily: 'monospace',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: colorScheme.onInverseSurface,
        ),
        actionTextColor: colorScheme.onInverseSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: colorScheme.onSurface, width: borderWidth),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.onSurface,
          foregroundColor: colorScheme.surface,
          shape: sharpShape,
          elevation: 0,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
          shape: sharpShape,
          side: BorderSide(color: colorScheme.onSurface, width: borderWidth),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
          shape: sharpShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(shape: sharpShape),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 4,
        activeTrackColor: colorScheme.onSurface,
        inactiveTrackColor: colorScheme.outline,
        thumbColor: colorScheme.onSurface,
        overlayColor: colorScheme.onSurface.withValues(alpha: 0.12),
        thumbShape: const _SquareSliderThumbShape(size: 16),
        trackShape: const RectangularSliderTrackShape(),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.onSurface,
        linearTrackColor: colorScheme.outlineVariant,
      ),
    );
  }
}

/// Sharp square thumb for monochrome brutalist sliders.
class _SquareSliderThumbShape extends SliderComponentShape {
  const _SquareSliderThumbShape({required this.size});

  final double size;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => Size.square(size);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final rect = Rect.fromCenter(center: center, width: size, height: size);
    final fillColor = sliderTheme.thumbColor ?? const Color(0xFFFFFFFF);
    canvas.drawRect(rect, Paint()..color = fillColor);
  }
}

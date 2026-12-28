import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_entry.dart';
import '../theme/omon_theme.dart';

/// Sharp-edged square app icon tile with isolated per-package icon updates.
class AppIconTile extends StatelessWidget {
  const AppIconTile({
    super.key,
    required this.app,
    required this.iconListenable,
    required this.showBorders,
    required this.onTap,
    required this.onLongPress,
    this.displayLabel,
    this.showLabel = true,
    this.iconSize = 52,
    this.overWallpaper = false,
    this.useDarkForeground = false,
  });

  final AppEntry app;
  final ValueListenable<Uint8List?> iconListenable;
  final bool showBorders;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final String? displayLabel;
  final bool showLabel;
  final double iconSize;
  final bool overWallpaper;
  final bool useDarkForeground;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final labelColor = overWallpaper
        ? (useDarkForeground ? const Color(0xFF000000) : const Color(0xFFFFFFFF))
        : colorScheme.onSurface;

    final labelShadows = overWallpaper
        ? (useDarkForeground
              ? const <Shadow>[
                  Shadow(
                    color: Color(0x38FFFFFF),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ]
              : const <Shadow>[
                  Shadow(
                    color: Color(0x99000000),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ])
        : null;

    final labelText = displayLabel ?? app.label;

    return Semantics(
      button: true,
      label: labelText,
      child: InkWell(
        borderRadius: BorderRadius.zero,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        onLongPress: () {
          HapticFeedback.mediumImpact();
          onLongPress();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              SharpAppIcon(
                label: labelText,
                iconListenable: iconListenable,
                size: iconSize,
                showBorder: showBorders,
                overWallpaper: overWallpaper,
                useDarkForeground: useDarkForeground,
              ),
              if (showLabel) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  labelText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: labelColor,
                    shadows: labelShadows,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Reusable 90-degree square icon frame backed by an isolated ValueListenable.
/// Renders nearest-neighbor pixel-art bitmaps generated natively by Kotlin.
class SharpAppIcon extends StatelessWidget {
  const SharpAppIcon({
    super.key,
    required this.label,
    required this.iconListenable,
    required this.size,
    required this.showBorder,
    this.monochrome = false,
    this.overWallpaper = false,
    this.useDarkForeground = false,
  });

  final String label;
  final ValueListenable<Uint8List?> iconListenable;
  final double size;
  final bool showBorder;

  /// Legacy compatibility flag; native Kotlin engine handles pixel-art styling.
  final bool monochrome;
  final bool overWallpaper;
  final bool useDarkForeground;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final frameBg = overWallpaper
        ? (useDarkForeground
              ? const Color(0xD8FFFFFF)
              : const Color(0xCC000000))
        : colorScheme.surface;
    final borderColor = overWallpaper
        ? (useDarkForeground
              ? const Color(0x99000000)
              : const Color(0x88FFFFFF))
        : colorScheme.onSurface.withValues(alpha: 0.36);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: frameBg,
        borderRadius: BorderRadius.zero,
        border: showBorder
            ? Border.all(
                color: borderColor,
                width: OmonTheme.thinBorderWidth,
              )
            : null,
      ),
      child: ValueListenableBuilder<Uint8List?>(
        valueListenable: iconListenable,
        builder: (context, bytes, _) {
          if (bytes == null) {
            final initial = label.isNotEmpty
                ? label.substring(0, 1).toUpperCase()
                : '?';
            return Center(
              child: Text(
                initial,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: size * 0.4,
                  fontWeight: FontWeight.w700,
                  color: overWallpaper
                      ? (useDarkForeground
                            ? const Color(0xFF000000)
                            : const Color(0xFFFFFFFF))
                      : colorScheme.onSurface,
                ),
              ),
            );
          }

          return Image.memory(
            bytes,
            width: size,
            height: size,
            cacheWidth: 120,
            cacheHeight: 120,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            filterQuality: FilterQuality.none,
          );
        },
      ),
    );
  }
}

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

/// Supported UI locales; English is the primary default.
enum AppLocale { en, tr }

/// Layout mode for the app drawer.
enum DrawerLayout { grid, list }

/// Icon size presets for the app drawer and home screen.
enum IconSizePreset { compact, medium, large }

/// Actions available for home screen gestures.
enum GestureAction { none, notifications, search, settings }

/// Immutable launcher configuration persisted as JSON in SharedPreferences.
@immutable
class LauncherSettings {
  const LauncherSettings({
    this.locale = AppLocale.en,
    this.themeMode = ThemeMode.dark,
    this.solidCanvas = false,
    this.wallpaperDim = 0.35,
    this.monochromeIcons = true,
    this.showBorders = true,
    this.use24HourClock = true,
    this.showBattery = true,
    this.showAtAGlance = true,
    this.showSearchPill = true,
    this.showHomeLabels = true,
    this.showDock = true,
    this.dockSlots = 5,
    this.doubleTapAction = GestureAction.search,
    this.swipeDownAction = GestureAction.notifications,
    this.drawerLayout = DrawerLayout.grid,
    this.drawerColumns = 4,
    this.iconSizePreset = IconSizePreset.medium,
    this.showDrawerLabels = true,
    this.showRecentApps = true,
    this.showAlphabetIndex = true,
    this.autoFocusSearch = false,
    this.dockPackages = const <String>[],
    this.homePackages = const <String>[],
    this.hiddenPackages = const <String>[],
    this.launchCounts = const <String, int>{},
    this.dockInitialized = false,
  });

  final AppLocale locale;
  final ThemeMode themeMode;
  final bool solidCanvas;
  final double wallpaperDim;
  final bool monochromeIcons;
  final bool showBorders;
  final bool use24HourClock;
  final bool showBattery;
  final bool showAtAGlance;
  final bool showSearchPill;
  final bool showHomeLabels;
  final bool showDock;
  final int dockSlots;
  final GestureAction doubleTapAction;
  final GestureAction swipeDownAction;
  final DrawerLayout drawerLayout;
  final int drawerColumns;
  final IconSizePreset iconSizePreset;
  final bool showDrawerLabels;
  final bool showRecentApps;
  final bool showAlphabetIndex;
  final bool autoFocusSearch;
  final List<String> dockPackages;
  final List<String> homePackages;
  final List<String> hiddenPackages;
  final Map<String, int> launchCounts;
  final bool dockInitialized;

  /// Resolved logical pixel size for app icons based on [iconSizePreset].
  double get resolvedIconSize {
    return switch (iconSizePreset) {
      IconSizePreset.compact => 44.0,
      IconSizePreset.medium => 52.0,
      IconSizePreset.large => 60.0,
    };
  }

  LauncherSettings copyWith({
    AppLocale? locale,
    ThemeMode? themeMode,
    bool? solidCanvas,
    double? wallpaperDim,
    bool? monochromeIcons,
    bool? showBorders,
    bool? use24HourClock,
    bool? showBattery,
    bool? showAtAGlance,
    bool? showSearchPill,
    bool? showHomeLabels,
    bool? showDock,
    int? dockSlots,
    GestureAction? doubleTapAction,
    GestureAction? swipeDownAction,
    DrawerLayout? drawerLayout,
    int? drawerColumns,
    IconSizePreset? iconSizePreset,
    bool? showDrawerLabels,
    bool? showRecentApps,
    bool? showAlphabetIndex,
    bool? autoFocusSearch,
    List<String>? dockPackages,
    List<String>? homePackages,
    List<String>? hiddenPackages,
    Map<String, int>? launchCounts,
    bool? dockInitialized,
  }) {
    return LauncherSettings(
      locale: locale ?? this.locale,
      themeMode: themeMode ?? this.themeMode,
      solidCanvas: solidCanvas ?? this.solidCanvas,
      wallpaperDim: (wallpaperDim ?? this.wallpaperDim).clamp(0.0, 0.85),
      monochromeIcons: monochromeIcons ?? this.monochromeIcons,
      showBorders: showBorders ?? this.showBorders,
      use24HourClock: use24HourClock ?? this.use24HourClock,
      showBattery: showBattery ?? this.showBattery,
      showAtAGlance: showAtAGlance ?? this.showAtAGlance,
      showSearchPill: showSearchPill ?? this.showSearchPill,
      showHomeLabels: showHomeLabels ?? this.showHomeLabels,
      showDock: showDock ?? this.showDock,
      dockSlots: (dockSlots ?? this.dockSlots).clamp(4, 5),
      doubleTapAction: doubleTapAction ?? this.doubleTapAction,
      swipeDownAction: swipeDownAction ?? this.swipeDownAction,
      drawerLayout: drawerLayout ?? this.drawerLayout,
      drawerColumns: (drawerColumns ?? this.drawerColumns).clamp(3, 5),
      iconSizePreset: iconSizePreset ?? this.iconSizePreset,
      showDrawerLabels: showDrawerLabels ?? this.showDrawerLabels,
      showRecentApps: showRecentApps ?? this.showRecentApps,
      showAlphabetIndex: showAlphabetIndex ?? this.showAlphabetIndex,
      autoFocusSearch: autoFocusSearch ?? this.autoFocusSearch,
      dockPackages: dockPackages ?? this.dockPackages,
      homePackages: homePackages ?? this.homePackages,
      hiddenPackages: hiddenPackages ?? this.hiddenPackages,
      launchCounts: launchCounts ?? this.launchCounts,
      dockInitialized: dockInitialized ?? this.dockInitialized,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'locale': locale.name,
      'themeMode': themeMode.name,
      'solidCanvas': solidCanvas,
      'wallpaperDim': wallpaperDim,
      'monochromeIcons': monochromeIcons,
      'showBorders': showBorders,
      'use24HourClock': use24HourClock,
      'showBattery': showBattery,
      'showAtAGlance': showAtAGlance,
      'showSearchPill': showSearchPill,
      'showHomeLabels': showHomeLabels,
      'showDock': showDock,
      'dockSlots': dockSlots,
      'doubleTapAction': doubleTapAction.name,
      'swipeDownAction': swipeDownAction.name,
      'drawerLayout': drawerLayout.name,
      'drawerColumns': drawerColumns,
      'iconSizePreset': iconSizePreset.name,
      'showDrawerLabels': showDrawerLabels,
      'showRecentApps': showRecentApps,
      'showAlphabetIndex': showAlphabetIndex,
      'autoFocusSearch': autoFocusSearch,
      'dockPackages': dockPackages,
      'homePackages': homePackages,
      'hiddenPackages': hiddenPackages,
      'launchCounts': launchCounts,
      'dockInitialized': dockInitialized,
    };
  }

  String encode() => jsonEncode(toJson());

  static LauncherSettings decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const LauncherSettings();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return const LauncherSettings();
      }

      final locale = _enumByName(
        AppLocale.values,
        decoded['locale'],
        AppLocale.en,
      );
      final themeMode = _enumByName(
        ThemeMode.values,
        decoded['themeMode'],
        ThemeMode.dark,
      );
      final doubleTapAction = _enumByName(
        GestureAction.values,
        decoded['doubleTapAction'],
        GestureAction.search,
      );
      final swipeDownAction = _enumByName(
        GestureAction.values,
        decoded['swipeDownAction'],
        GestureAction.notifications,
      );
      final drawerLayout = _enumByName(
        DrawerLayout.values,
        decoded['drawerLayout'],
        DrawerLayout.grid,
      );
      final iconSizePreset = _enumByName(
        IconSizePreset.values,
        decoded['iconSizePreset'],
        IconSizePreset.medium,
      );

      final rawCounts = decoded['launchCounts'];
      final counts = <String, int>{};
      if (rawCounts is Map) {
        for (final entry in rawCounts.entries) {
          final key = entry.key;
          final val = entry.value;
          if (key is String && val is num) {
            counts[key] = val.toInt();
          }
        }
      }

      return LauncherSettings(
        locale: locale,
        themeMode: themeMode,
        solidCanvas: (decoded['solidCanvas'] as bool?) ?? false,
        wallpaperDim: ((decoded['wallpaperDim'] as num?)?.toDouble() ?? 0.35)
            .clamp(0.0, 0.85),
        monochromeIcons: (decoded['monochromeIcons'] as bool?) ?? true,
        showBorders: (decoded['showBorders'] as bool?) ?? true,
        use24HourClock: (decoded['use24HourClock'] as bool?) ?? true,
        showBattery: (decoded['showBattery'] as bool?) ?? true,
        showAtAGlance: (decoded['showAtAGlance'] as bool?) ?? true,
        showSearchPill: (decoded['showSearchPill'] as bool?) ?? true,
        showHomeLabels: (decoded['showHomeLabels'] as bool?) ?? true,
        showDock: (decoded['showDock'] as bool?) ?? true,
        dockSlots: ((decoded['dockSlots'] as num?)?.toInt() ?? 5).clamp(4, 5),
        doubleTapAction: doubleTapAction,
        swipeDownAction: swipeDownAction,
        drawerLayout: drawerLayout,
        drawerColumns: ((decoded['drawerColumns'] as num?)?.toInt() ?? 4).clamp(
          3,
          5,
        ),
        iconSizePreset: iconSizePreset,
        showDrawerLabels: (decoded['showDrawerLabels'] as bool?) ?? true,
        showRecentApps: (decoded['showRecentApps'] as bool?) ?? true,
        showAlphabetIndex: (decoded['showAlphabetIndex'] as bool?) ?? true,
        autoFocusSearch: (decoded['autoFocusSearch'] as bool?) ?? false,
        dockPackages: _stringList(decoded['dockPackages']),
        homePackages: _stringList(decoded['homePackages']),
        hiddenPackages: _stringList(decoded['hiddenPackages']),
        launchCounts: counts,
        dockInitialized: (decoded['dockInitialized'] as bool?) ?? false,
      );
    } catch (_) {
      return const LauncherSettings();
    }
  }

  static T _enumByName<T extends Enum>(
    List<T> values,
    Object? rawName,
    T fallback,
  ) {
    if (rawName is! String) return fallback;
    for (final value in values) {
      if (value.name == rawName) return value;
    }
    return fallback;
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) return const <String>[];
    return value.whereType<String>().toList(growable: false);
  }
}

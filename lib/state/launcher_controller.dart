import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../l10n/app_strings.dart';
import '../models/app_entry.dart';
import '../models/launcher_settings.dart';
import '../services/native_launcher_service.dart';

/// Central state controller for Omon Launcher.
///
/// Icon bytes are delivered through per-package [ValueNotifier]s via
/// [iconListenableFor] so batch icon loads never trigger global widget rebuilds.
class LauncherController extends ChangeNotifier {
  LauncherController({NativeLauncherService? service})
    : _service = service ?? NativeLauncherService();

  final NativeLauncherService _service;

  List<AppEntry> _allApps = const <AppEntry>[];
  Map<String, AppEntry> _appsByPackage = const <String, AppEntry>{};

  // Cached derived views rebuilt whenever apps or settings change.
  List<AppEntry> _visibleDrawerApps = const <AppEntry>[];
  List<AppEntry> _hiddenApps = const <AppEntry>[];
  List<AppEntry> _dockApps = const <AppEntry>[];
  List<AppEntry> _homeApps = const <AppEntry>[];
  List<AppEntry> _recentApps = const <AppEntry>[];
  Set<String> _dockSet = const <String>{};
  Set<String> _homeSet = const <String>{};
  Set<String> _hiddenSet = const <String>{};

  // Per-package icon byte store and isolated listenables.
  final Map<String, Uint8List> _icons = <String, Uint8List>{};
  final Map<String, ValueNotifier<Uint8List?>> _iconNotifiers =
      <String, ValueNotifier<Uint8List?>>{};
  final Set<String> _pendingIconLoads = <String>{};
  int _iconLoadGeneration = 0;

  LauncherSettings _settings = const LauncherSettings();
  SystemInfo _systemInfo = const SystemInfo();

  bool _isLoading = true;
  String? _loadError;
  int _homePressTick = 0;
  bool _disposed = false;

  bool get isLoading => _isLoading;
  String? get loadError => _loadError;
  LauncherSettings get settings => _settings;
  AppStrings get strings => AppStrings.of(_settings.locale);
  SystemInfo get systemInfo => _systemInfo;
  int get homePressTick => _homePressTick;

  List<AppEntry> get allApps => _allApps;
  List<AppEntry> get visibleDrawerApps => _visibleDrawerApps;
  List<AppEntry> get hiddenApps => _hiddenApps;
  List<AppEntry> get dockApps => _dockApps;
  List<AppEntry> get homeApps => _homeApps;
  List<AppEntry> get recentApps => _recentApps;

  bool isPinnedToDock(String packageName) => _dockSet.contains(packageName);

  bool isPinnedToHome(String packageName) => _homeSet.contains(packageName);

  bool isHidden(String packageName) => _hiddenSet.contains(packageName);

  int launchCountFor(String packageName) =>
      _settings.launchCounts[packageName] ?? 0;

  String? customLabelFor(String packageName) =>
      _settings.customLabels[packageName];

  /// Display label preferring a user-assigned custom label over the Android default.
  String displayLabelFor(AppEntry app) {
    final custom = _settings.customLabels[app.packageName];
    if (custom != null && custom.trim().isNotEmpty) {
      return custom.trim();
    }
    return app.label;
  }

  String indexLetterFor(AppEntry app) =>
      AppEntry.indexLetterFor(displayLabelFor(app));

  bool canMoveInDock(String packageName, int delta) {
    final idx = _settings.dockPackages.indexOf(packageName);
    if (idx < 0) return false;
    final target = idx + delta;
    return target >= 0 && target < _settings.dockPackages.length;
  }

  bool canMoveOnHome(String packageName, int delta) {
    final idx = _settings.homePackages.indexOf(packageName);
    if (idx < 0) return false;
    final target = idx + delta;
    return target >= 0 && target < _settings.homePackages.length;
  }

  Uint8List? iconFor(String packageName) => _icons[packageName];

  /// Returns an isolated [ValueListenable] for a single package's icon bytes.
  /// Only this package's tile rebuilds when its icon finishes loading.
  ValueListenable<Uint8List?> iconListenableFor(String packageName) {
    return _iconNotifiers.putIfAbsent(
      packageName,
      () => ValueNotifier<Uint8List?>(_icons[packageName]),
    );
  }

  Future<void> initialize() async {
    _service.setNativeCallbacks(
      onHomePressed: () {
        if (_disposed) return;
        _homePressTick++;
        notifyListeners();
      },
      onAppsChanged: () {
        if (_disposed) return;
        unawaited(refreshApps());
      },
      onLauncherResumed: () {
        if (_disposed) return;
        unawaited(refreshSystemInfo());
      },
      onWallpaperColorsChanged: () {
        if (_disposed) return;
        unawaited(refreshSystemInfo());
      },
    );

    _isLoading = true;
    _loadError = null;
    notifyListeners();

    try {
      final results = await Future.wait<Object?>([
        _service.loadPrefs(),
        _service.getSystemInfo(),
        _service.getInstalledApps(),
      ]);
      if (_disposed) return;

      _settings = LauncherSettings.decode(results[0] as String?);
      _systemInfo = results[1] as SystemInfo;
      _setApps(results[2] as List<AppEntry>);

      if (!_settings.dockInitialized && _allApps.isNotEmpty) {
        final seeded = _pickInitialDockPackages(_allApps, _settings.dockSlots);
        _settings = _settings.copyWith(
          dockPackages: seeded,
          dockInitialized: true,
        );
        unawaited(_persistSettings());
      }

      _rebuildDerivedLists();
      _isLoading = false;
      notifyListeners();

      // Priority-load dock & home icons immediately, then remaining drawer icons in batches.
      unawaited(_preloadIconsProgressively());
    } catch (e) {
      if (_disposed) return;
      _isLoading = false;
      _loadError = '${strings.loadErrorTitle}: $e';
      notifyListeners();
    }
  }

  Future<void> refreshApps() async {
    try {
      final apps = await _service.getInstalledApps();
      if (_disposed) return;
      _setApps(apps);
      _rebuildDerivedLists();
      _loadError = null;
      notifyListeners();
      unawaited(_preloadIconsProgressively());
    } catch (e) {
      if (_disposed) return;
      _loadError = '${strings.loadErrorTitle}: $e';
      notifyListeners();
    }
  }

  Future<void> refreshSystemInfo() async {
    try {
      final info = await _service.getSystemInfo();
      if (_disposed || info == _systemInfo) return;
      _systemInfo = info;
      notifyListeners();
    } catch (_) {
      // Non-fatal refresh failure.
    }
  }

  void _setApps(List<AppEntry> apps) {
    _allApps = apps;
    _appsByPackage = <String, AppEntry>{
      for (final app in apps) app.packageName: app,
    };
    // Evict cached bytes for uninstalled packages.
    _icons.removeWhere((pkg, _) => !_appsByPackage.containsKey(pkg));
  }

  void _rebuildDerivedLists() {
    final hiddenSet = _settings.hiddenPackages.toSet();
    final dockSet = _settings.dockPackages.toSet();
    final homeSet = _settings.homePackages.toSet();

    _hiddenSet = hiddenSet;
    _dockSet = dockSet;
    _homeSet = homeSet;

    final visible = <AppEntry>[];
    final hidden = <AppEntry>[];
    for (final app in _allApps) {
      if (hiddenSet.contains(app.packageName)) {
        hidden.add(app);
      } else {
        visible.add(app);
      }
    }
    visible.sort((a, b) {
      switch (_settings.drawerSortOrder) {
        case DrawerSortOrder.mostUsed:
          final ca = _settings.launchCounts[a.packageName] ?? 0;
          final cb = _settings.launchCounts[b.packageName] ?? 0;
          if (ca != cb) return cb.compareTo(ca);
          break;
        case DrawerSortOrder.newest:
          if (a.firstInstallTime != b.firstInstallTime) {
            return b.firstInstallTime.compareTo(a.firstInstallTime);
          }
          break;
        case DrawerSortOrder.alphabetical:
          break;
      }
      return displayLabelFor(
        a,
      ).toLowerCase().compareTo(displayLabelFor(b).toLowerCase());
    });
    _visibleDrawerApps = List<AppEntry>.unmodifiable(visible);
    _hiddenApps = List<AppEntry>.unmodifiable(hidden);

    final dock = <AppEntry>[];
    for (final pkg in _settings.dockPackages) {
      final entry = _appsByPackage[pkg];
      if (entry != null) {
        dock.add(entry);
      }
      if (dock.length >= _settings.dockSlots) break;
    }
    _dockApps = List<AppEntry>.unmodifiable(dock);

    final home = <AppEntry>[];
    for (final pkg in _settings.homePackages) {
      if (hiddenSet.contains(pkg)) continue;
      final entry = _appsByPackage[pkg];
      if (entry != null) {
        home.add(entry);
      }
    }
    _homeApps = List<AppEntry>.unmodifiable(home);

    if (!_settings.showRecentApps || _settings.launchCounts.isEmpty) {
      _recentApps = const <AppEntry>[];
    } else {
      final scored = <MapEntry<AppEntry, int>>[];
      for (final entry in _settings.launchCounts.entries) {
        if (entry.value <= 0 || hiddenSet.contains(entry.key)) continue;
        final app = _appsByPackage[entry.key];
        if (app != null) {
          scored.add(MapEntry<AppEntry, int>(app, entry.value));
        }
      }
      scored.sort((a, b) => b.value.compareTo(a.value));
      _recentApps = List<AppEntry>.unmodifiable(
        scored.take(_settings.drawerColumns).map((e) => e.key),
      );
    }
  }

  Future<void> _preloadIconsProgressively() async {
    if (_disposed) return;
    final generation = _iconLoadGeneration;

    final priority = <String>[
      ..._settings.dockPackages,
      ..._settings.homePackages,
      ..._recentApps.map((e) => e.packageName),
    ];
    await _loadIconBatch(priority, generation: generation);
    if (_disposed || generation != _iconLoadGeneration) return;

    final remaining = _allApps
        .map((e) => e.packageName)
        .where((pkg) => !_icons.containsKey(pkg))
        .toList(growable: false);

    const batchSize = 16;
    for (var i = 0; i < remaining.length; i += batchSize) {
      if (_disposed || generation != _iconLoadGeneration) return;
      final end = (i + batchSize < remaining.length)
          ? i + batchSize
          : remaining.length;
      await _loadIconBatch(remaining.sublist(i, end), generation: generation);
    }
  }

  Future<void> _loadIconBatch(
    List<String> packages, {
    required int generation,
  }) async {
    if (_disposed || packages.isEmpty || generation != _iconLoadGeneration) {
      return;
    }

    final toFetch = <String>[];
    final seen = <String>{};
    for (final pkg in packages) {
      if (pkg.isEmpty ||
          !seen.add(pkg) ||
          _icons.containsKey(pkg) ||
          _pendingIconLoads.contains(pkg)) {
        continue;
      }
      toFetch.add(pkg);
    }
    if (toFetch.isEmpty) return;

    final style = _settings.iconStyle.name;
    final gridSize = _settings.pixelGridSize;
    _pendingIconLoads.addAll(toFetch);
    try {
      final loaded = await _service.getAppIcons(
        toFetch,
        style: style,
        gridSize: gridSize,
      );
      if (_disposed || generation != _iconLoadGeneration || loaded.isEmpty) {
        return;
      }

      // Update only individual icon ValueNotifiers (never global notifyListeners).
      for (final entry in loaded.entries) {
        _icons[entry.key] = entry.value;
        final notifier = _iconNotifiers[entry.key];
        if (notifier != null) {
          notifier.value = entry.value;
        }
      }
    } catch (_) {
      // Ignore individual icon load errors; monogram fallback remains clean.
    } finally {
      if (generation == _iconLoadGeneration) {
        _pendingIconLoads.removeAll(toFetch);
      }
    }
  }

  Future<bool> launchApp(AppEntry app) async {
    final ok = await _service.launchApp(
      app.packageName,
      activityName: app.activityName,
    );
    if (ok && !_disposed) {
      final counts = Map<String, int>.from(_settings.launchCounts);
      counts[app.packageName] = (counts[app.packageName] ?? 0) + 1;
      _settings = _settings.copyWith(launchCounts: counts);
      _rebuildDerivedLists();
      notifyListeners();
      unawaited(_persistSettings());
    }
    return ok;
  }

  Future<void> openAppInfo(String packageName) =>
      _service.openAppInfo(packageName);

  Future<void> uninstallApp(String packageName) =>
      _service.uninstallApp(packageName);

  Future<void> openWallpaperPicker() => _service.openWallpaperPicker();

  Future<void> openHomeSettings() => _service.openHomeSettings();

  Future<void> expandNotifications() => _service.expandNotifications();

  Future<void> openClockApp() => _service.openClockApp();

  Future<void> openCalendarApp() => _service.openCalendarApp();

  Future<void> togglePinToDock(String packageName) async {
    final list = List<String>.from(_settings.dockPackages);
    if (list.contains(packageName)) {
      list.remove(packageName);
    } else {
      if (list.length >= _settings.dockSlots) {
        list.removeLast();
      }
      list.add(packageName);
    }
    _settings = _settings.copyWith(dockPackages: list);
    _rebuildDerivedLists();
    notifyListeners();
    await _persistSettings();
  }

  Future<void> togglePinToHome(String packageName) async {
    final list = List<String>.from(_settings.homePackages);
    if (list.contains(packageName)) {
      list.remove(packageName);
    } else {
      list.add(packageName);
    }
    _settings = _settings.copyWith(homePackages: list);
    _rebuildDerivedLists();
    notifyListeners();
    await _persistSettings();
  }

  Future<void> toggleHiddenApp(String packageName) async {
    final hidden = List<String>.from(_settings.hiddenPackages);
    final home = List<String>.from(_settings.homePackages);
    final dock = List<String>.from(_settings.dockPackages);
    if (hidden.contains(packageName)) {
      hidden.remove(packageName);
    } else {
      hidden.add(packageName);
      home.remove(packageName);
      dock.remove(packageName);
    }
    _settings = _settings.copyWith(
      hiddenPackages: hidden,
      homePackages: home,
      dockPackages: dock,
    );
    _rebuildDerivedLists();
    notifyListeners();
    await _persistSettings();
  }

  Future<void> moveInDock(String packageName, int delta) async {
    final list = List<String>.from(_settings.dockPackages);
    final idx = list.indexOf(packageName);
    final target = idx + delta;
    if (idx < 0 || target < 0 || target >= list.length) return;
    final item = list.removeAt(idx);
    list.insert(target, item);
    _settings = _settings.copyWith(dockPackages: list);
    _rebuildDerivedLists();
    notifyListeners();
    await _persistSettings();
  }

  Future<void> moveOnHome(String packageName, int delta) async {
    final list = List<String>.from(_settings.homePackages);
    final idx = list.indexOf(packageName);
    final target = idx + delta;
    if (idx < 0 || target < 0 || target >= list.length) return;
    final item = list.removeAt(idx);
    list.insert(target, item);
    _settings = _settings.copyWith(homePackages: list);
    _rebuildDerivedLists();
    notifyListeners();
    await _persistSettings();
  }

  Future<void> setCustomLabel(String packageName, String? label) async {
    final nextLabels = Map<String, String>.from(_settings.customLabels);
    final trimmed = label?.trim() ?? '';
    if (trimmed.isEmpty) {
      nextLabels.remove(packageName);
    } else {
      nextLabels[packageName] = trimmed;
    }
    _settings = _settings.copyWith(customLabels: nextLabels);
    _rebuildDerivedLists();
    notifyListeners();
    await _persistSettings();
  }

  Future<void> setQuickNote(String note) async {
    _settings = _settings.copyWith(quickNote: note.trim());
    notifyListeners();
    await _persistSettings();
  }

  /// Exports the full configuration as pretty-printed JSON.
  String exportSettingsJson() => _settings.encode();

  /// Validates and imports a JSON backup string, returning `true` on success.
  Future<bool> importSettingsJson(String raw) async {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    try {
      final parsed = jsonDecode(trimmed);
      if (parsed is! Map<String, dynamic>) {
        return false;
      }
    } catch (_) {
      return false;
    }
    final previous = _settings;
    final decoded = LauncherSettings.decode(trimmed);
    await updateSettings(decoded);
    if (previous.dockPackages != decoded.dockPackages &&
        decoded.dockPackages.isEmpty &&
        _allApps.isNotEmpty) {
      // Keep an initialized dock if imported backup omitted dockPackages.
      final seeded = _pickInitialDockPackages(_allApps, decoded.dockSlots);
      _settings = _settings.copyWith(
        dockPackages: seeded,
        dockInitialized: true,
      );
      _rebuildDerivedLists();
      notifyListeners();
      await _persistSettings();
    }
    return true;
  }

  Future<void> updateSettings(LauncherSettings next) async {
    final iconsChanged =
        next.iconStyle != _settings.iconStyle ||
        next.pixelGridSize != _settings.pixelGridSize;
    _settings = next;
    _rebuildDerivedLists();
    notifyListeners();
    if (iconsChanged) {
      _reloadIconsForStyleChange();
    }
    await _persistSettings();
  }

  /// Resets all preferences to factory defaults, re-seeds dock apps, and persists.
  Future<void> resetSettings() async {
    final previousIconStyle = _settings.iconStyle;
    final previousGridSize = _settings.pixelGridSize;
    const defaults = LauncherSettings();
    final seeded = _allApps.isNotEmpty
        ? _pickInitialDockPackages(_allApps, defaults.dockSlots)
        : const <String>[];
    _settings = defaults.copyWith(
      dockPackages: seeded,
      dockInitialized: _allApps.isNotEmpty,
    );
    _rebuildDerivedLists();
    notifyListeners();
    if (_settings.iconStyle != previousIconStyle ||
        _settings.pixelGridSize != previousGridSize) {
      _reloadIconsForStyleChange();
    }
    await _persistSettings();
  }

  void _reloadIconsForStyleChange() {
    _iconLoadGeneration++;
    _icons.clear();
    _pendingIconLoads.clear();
    unawaited(_preloadIconsProgressively());
  }

  Future<void> _persistSettings() async {
    try {
      await _service.savePrefs(_settings.encode());
    } catch (_) {
      // Non-fatal persistence error.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final notifier in _iconNotifiers.values) {
      notifier.dispose();
    }
    _iconNotifiers.clear();
    super.dispose();
  }

  static List<String> _pickInitialDockPackages(
    List<AppEntry> apps,
    int maxSlots,
  ) {
    final categories = <List<String>>[
      <String>['dialer', 'phone', 'telecom', 'telefon', 'contacts'],
      <String>['messaging', 'mms', 'sms', 'mesaj', 'whatsapp', 'telegram'],
      <String>['chrome', 'firefox', 'brave', 'browser', 'opera', 'edge'],
      <String>[
        'oplus.camera',
        'android.camera',
        'googlecamera',
        'kamera',
        'camera',
      ],
      <String>['photos', 'gallery', 'galeri', 'settings', 'ayarlar'],
    ];

    final chosen = <String>[];
    for (final keywords in categories) {
      if (chosen.length >= maxSlots) break;
      final matches = apps.where((app) {
        if (chosen.contains(app.packageName)) return false;
        final pkgLower = app.packageName.toLowerCase();
        final labelLower = app.label.toLowerCase();
        return keywords.any(
          (k) => pkgLower.contains(k) || labelLower.contains(k),
        );
      }).toList();
      if (matches.isNotEmpty) {
        // Prefer system/stock apps first (e.g. stock Camera over third-party camera tools).
        matches.sort((a, b) {
          if (a.isSystemApp != b.isSystemApp) {
            return a.isSystemApp ? -1 : 1;
          }
          return 0;
        });
        chosen.add(matches.first.packageName);
      }
    }

    for (final app in apps) {
      if (chosen.length >= maxSlots) break;
      if (!chosen.contains(app.packageName)) {
        chosen.add(app.packageName);
      }
    }

    return chosen;
  }
}

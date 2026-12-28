import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omon_launcher/l10n/app_strings.dart';
import 'package:omon_launcher/main.dart';
import 'package:omon_launcher/models/app_entry.dart';
import 'package:omon_launcher/models/launcher_settings.dart';
import 'package:omon_launcher/services/native_launcher_service.dart';
import 'package:omon_launcher/state/launcher_controller.dart';
import 'package:omon_launcher/theme/omon_theme.dart';

class _FakeNativeLauncherService extends NativeLauncherService {
  _FakeNativeLauncherService({
    this.installedApps = const <AppEntry>[],
    this.iconsByPackage = const <String, Uint8List>{},
    this.iconsByStyleAndPackage = const <String, Map<String, Uint8List>>{},
  });

  final List<AppEntry> installedApps;
  final Map<String, Uint8List> iconsByPackage;
  final Map<String, Map<String, Uint8List>> iconsByStyleAndPackage;
  final List<String> requestedIconStyles = <String>[];
  final List<int> requestedGridSizes = <int>[];
  String? savedPrefs;

  @override
  void setNativeCallbacks({
    VoidCallback? onHomePressed,
    VoidCallback? onAppsChanged,
    VoidCallback? onLauncherResumed,
    VoidCallback? onWallpaperColorsChanged,
  }) {}

  @override
  Future<List<AppEntry>> getInstalledApps() async => installedApps;

  @override
  Future<Map<String, Uint8List>> getAppIcons(
    List<String> packages, {
    String style = 'pixelMono',
    int gridSize = 20,
  }) async {
    requestedIconStyles.add(style);
    requestedGridSizes.add(gridSize);
    final source = iconsByStyleAndPackage[style] ?? iconsByPackage;
    return <String, Uint8List>{
      for (final pkg in packages)
        if (source.containsKey(pkg)) pkg: source[pkg]!,
    };
  }

  @override
  Future<SystemInfo> getSystemInfo() async =>
      const SystemInfo(batteryLevel: 88, isDefaultLauncher: true);

  @override
  Future<String?> loadPrefs() async => null;

  @override
  Future<void> savePrefs(String json) async {
    savedPrefs = json;
  }
}

void main() {
  group('AppEntry English & Turkish search', () {
    const settingsApp = AppEntry(
      packageName: 'com.android.settings',
      activityName: 'com.android.settings.Settings',
      label: 'Ayarlar',
      isSystemApp: true,
      isAdaptiveIcon: true,
      firstInstallTime: 0,
    );

    const photoApp = AppEntry(
      packageName: 'com.google.android.apps.photos',
      activityName: 'Photos',
      label: 'Fotoğraflar',
      isSystemApp: true,
      isAdaptiveIcon: true,
      firstInstallTime: 0,
    );

    const bankApp = AppEntry(
      packageName: 'com.pozitron.iscep',
      activityName: 'Main',
      label: 'İş Bankası',
      isSystemApp: false,
      isAdaptiveIcon: true,
      firstInstallTime: 0,
    );

    const instagramApp = AppEntry(
      packageName: 'com.instagram.android',
      activityName: 'Main',
      label: 'Instagram',
      isSystemApp: false,
      isAdaptiveIcon: true,
      firstInstallTime: 0,
    );

    const numericApp = AppEntry(
      packageName: 'com.onepassword.android',
      activityName: 'Main',
      label: '1Password',
      isSystemApp: false,
      isAdaptiveIcon: true,
      firstInstallTime: 0,
    );

    test('matches case-insensitively across English and Turkish folding', () {
      expect(settingsApp.matchesQuery('ayar'), isTrue);
      expect(settingsApp.matchesQuery('settings'), isTrue);
      expect(settingsApp.matchesQuery('sys', customLabel: 'System Panel'), isTrue);
      expect(photoApp.matchesQuery('fotograflar'), isTrue);
      expect(photoApp.matchesQuery('FOTOĞ'), isTrue);
      expect(bankApp.matchesQuery('is bankasi'), isTrue);
      expect(bankApp.matchesQuery('iş'), isTrue);
      expect(instagramApp.matchesQuery('insta'), isTrue);
      expect(instagramApp.matchesQuery('INSTA'), isTrue);
      expect(settingsApp.matchesQuery('kamera'), isFalse);
    });

    test('computes index letters for English, Turkish, and symbols', () {
      expect(settingsApp.indexLetter, 'A');
      expect(bankApp.indexLetter, 'İ');
      expect(instagramApp.indexLetter, 'I');
      expect(numericApp.indexLetter, '#');
    });
  });

  group('AppStrings localization', () {
    test('defaults to crisp English strings and formats dates uppercase', () {
      final en = AppStrings.of(AppLocale.en);
      expect(en.appTitle, 'Omon Launcher');
      expect(en.searchApps, 'Search apps');
      expect(en.settings, 'Settings');
      expect(en.pinToDock, 'Pin to dock');
      expect(en.hiddenSnackbar('Camera'), 'Camera hidden');
      expect(en.sectionHiddenApps(3), 'Hidden Apps (3)');
      expect(en.iconStyleTitle, 'Icon style');
      expect(en.iconStylePixelMono, 'Pixel B&W');
      expect(en.iconStylePixelColor, 'Pixel Color');
      expect(en.iconStyleOriginal, 'Original');
      expect(en.pixelGridTitle, 'Pixel grid');
      expect(en.allApps, 'All apps');
      expect(en.formatDate(DateTime(2026, 12, 19)), 'SAT, DEC 19');
    });

    test('provides full Turkish strings and Turkish brutalist dates', () {
      final tr = AppStrings.of(AppLocale.tr);
      expect(tr.appTitle, 'Omon Launcher');
      expect(tr.searchApps, 'Uygulama ara');
      expect(tr.settings, 'Ayarlar');
      expect(tr.pinToDock, 'Alt çubuğa sabitle');
      expect(tr.hiddenSnackbar('Kamera'), 'Kamera gizlendi');
      expect(tr.sectionHiddenApps(2), 'Gizli Uygulamalar (2)');
      expect(tr.iconStyleTitle, 'Simge stili');
      expect(tr.iconStylePixelMono, 'Piksel S/B');
      expect(tr.iconStylePixelColor, 'Piksel Renkli');
      expect(tr.iconStyleOriginal, 'Orijinal');
      expect(tr.pixelGridTitle, 'Piksel çözünürlüğü');
      expect(tr.allApps, 'Tüm uygulamalar');
      expect(tr.formatDate(DateTime(2026, 12, 19)), 'CMT, 19 ARA');
    });

    test('OmonTheme.upper handles Turkish dotted and dotless I cleanly', () {
      expect(OmonTheme.upper('settings'), 'SETTINGS');
      expect(OmonTheme.upper('ayarları', turkish: true), 'AYARLARI');
      expect(OmonTheme.upper('simge stili', turkish: true), 'SİMGE STİLİ');
    });
  });

  group('LauncherSettings serialization & defaults', () {
    test('uses English dark brutalist defaults', () {
      const defaults = LauncherSettings();
      expect(defaults.locale, AppLocale.en);
      expect(defaults.themeMode, ThemeMode.dark);
      expect(defaults.solidCanvas, isTrue);
      expect(defaults.wallpaperDim, 0.35);
      expect(defaults.iconStyle, IconStyle.pixelMono);
      expect(defaults.pixelGridSize, 20);
      expect(defaults.monochromeIcons, isTrue);
      expect(defaults.showBorders, isTrue);
      expect(defaults.use24HourClock, isTrue);
      expect(defaults.showBattery, isTrue);
      expect(defaults.showAtAGlance, isTrue);
      expect(defaults.showSystemStats, isFalse);
      expect(defaults.showQuickNote, isFalse);
      expect(defaults.quickNote, '');
      expect(defaults.drawerSortOrder, DrawerSortOrder.alphabetical);
      expect(defaults.customLabels, isEmpty);
      expect(defaults.showSearchPill, isTrue);
      expect(defaults.showHomeLabels, isTrue);
      expect(defaults.showDock, isTrue);
      expect(defaults.dockSlots, 5);
      expect(defaults.doubleTapAction, GestureAction.search);
      expect(defaults.swipeDownAction, GestureAction.notifications);
      expect(defaults.drawerLayout, DrawerLayout.grid);
      expect(defaults.drawerColumns, 4);
      expect(defaults.iconSizePreset, IconSizePreset.medium);
      expect(defaults.resolvedIconSize, 52.0);
      expect(defaults.showDrawerLabels, isTrue);
      expect(defaults.showRecentApps, isTrue);
      expect(defaults.showAlphabetIndex, isTrue);
      expect(defaults.autoFocusSearch, isFalse);
    });

    test('resolves icon sizes and clamps numeric bounds', () {
      expect(
        const LauncherSettings(
          iconSizePreset: IconSizePreset.compact,
        ).resolvedIconSize,
        44.0,
      );
      expect(
        const LauncherSettings(
          iconSizePreset: IconSizePreset.medium,
        ).resolvedIconSize,
        52.0,
      );
      expect(
        const LauncherSettings(
          iconSizePreset: IconSizePreset.large,
        ).resolvedIconSize,
        60.0,
      );

      final clamped = const LauncherSettings().copyWith(
        wallpaperDim: 1.5,
        dockSlots: 9,
        drawerColumns: 1,
        pixelGridSize: 99,
      );
      expect(clamped.wallpaperDim, 0.85);
      expect(clamped.dockSlots, 5);
      expect(clamped.drawerColumns, 3);
      expect(clamped.pixelGridSize, 20);
      expect(
        const LauncherSettings().copyWith(pixelGridSize: 16).pixelGridSize,
        16,
      );
      expect(
        const LauncherSettings().copyWith(pixelGridSize: 24).pixelGridSize,
        24,
      );
    });

    test('round-trips JSON faithfully with all fields', () {
      const original = LauncherSettings(
        locale: AppLocale.tr,
        themeMode: ThemeMode.light,
        solidCanvas: false,
        wallpaperDim: 0.72,
        iconStyle: IconStyle.pixelColor,
        pixelGridSize: 24,
        showBorders: false,
        use24HourClock: false,
        showBattery: false,
        showAtAGlance: false,
        showSystemStats: true,
        showQuickNote: true,
        quickNote: 'Read chapter 4',
        showSearchPill: false,
        showHomeLabels: false,
        showDock: false,
        dockSlots: 4,
        doubleTapAction: GestureAction.settings,
        swipeDownAction: GestureAction.none,
        drawerLayout: DrawerLayout.list,
        drawerSortOrder: DrawerSortOrder.mostUsed,
        drawerColumns: 3,
        iconSizePreset: IconSizePreset.large,
        showDrawerLabels: false,
        showRecentApps: false,
        showAlphabetIndex: false,
        autoFocusSearch: true,
        dockPackages: <String>['com.phone', 'com.browser'],
        homePackages: <String>['com.notes'],
        hiddenPackages: <String>['com.bloat'],
        launchCounts: <String, int>{'com.phone': 7},
        customLabels: <String, String>{'com.notes': 'JOT'},
        dockInitialized: true,
      );

      final restored = LauncherSettings.decode(original.encode());
      expect(restored.locale, AppLocale.tr);
      expect(restored.themeMode, ThemeMode.light);
      expect(restored.solidCanvas, isFalse);
      expect(restored.wallpaperDim, closeTo(0.72, 1e-9));
      expect(restored.iconStyle, IconStyle.pixelColor);
      expect(restored.pixelGridSize, 24);
      expect(restored.monochromeIcons, isFalse);
      expect(restored.showBorders, isFalse);
      expect(restored.use24HourClock, isFalse);
      expect(restored.showBattery, isFalse);
      expect(restored.showAtAGlance, isFalse);
      expect(restored.showSystemStats, isTrue);
      expect(restored.showQuickNote, isTrue);
      expect(restored.quickNote, 'Read chapter 4');
      expect(restored.showSearchPill, isFalse);
      expect(restored.showSearchPill, isFalse);
      expect(restored.showHomeLabels, isFalse);
      expect(restored.showDock, isFalse);
      expect(restored.dockSlots, 4);
      expect(restored.doubleTapAction, GestureAction.settings);
      expect(restored.swipeDownAction, GestureAction.none);
      expect(restored.drawerLayout, DrawerLayout.list);
      expect(restored.drawerSortOrder, DrawerSortOrder.mostUsed);
      expect(restored.drawerColumns, 3);
      expect(restored.iconSizePreset, IconSizePreset.large);
      expect(restored.resolvedIconSize, 60.0);
      expect(restored.showDrawerLabels, isFalse);
      expect(restored.showRecentApps, isFalse);
      expect(restored.showAlphabetIndex, isFalse);
      expect(restored.autoFocusSearch, isTrue);
      expect(restored.dockPackages, <String>['com.phone', 'com.browser']);
      expect(restored.homePackages, <String>['com.notes']);
      expect(restored.hiddenPackages, <String>['com.bloat']);
      expect(restored.launchCounts['com.phone'], 7);
      expect(restored.customLabels['com.notes'], 'JOT');
      expect(restored.dockInitialized, isTrue);
    });

    test('round-trips every IconStyle value and handles legacy monochromeIcons JSON', () {
      for (final style in IconStyle.values) {
        final encoded = LauncherSettings(iconStyle: style).encode();
        final decoded = LauncherSettings.decode(encoded);
        expect(decoded.iconStyle, style);
      }

      final legacyMono = LauncherSettings.decode('{"monochromeIcons":true}');
      expect(legacyMono.iconStyle, IconStyle.pixelMono);
      expect(legacyMono.solidCanvas, isTrue);

      final legacyOriginal = LauncherSettings.decode('{"monochromeIcons":false}');
      expect(legacyOriginal.iconStyle, IconStyle.original);
      expect(legacyOriginal.monochromeIcons, isFalse);
    });

    test('falls back safely on null or corrupt JSON', () {
      expect(LauncherSettings.decode(null).locale, AppLocale.en);
      expect(LauncherSettings.decode('').themeMode, ThemeMode.dark);
      expect(LauncherSettings.decode('{bad json').drawerColumns, 4);
    });
  });

  group('LauncherController performance & state', () {
    test(
      'delivers icons via per-package ValueListenable without global notifyListeners',
      () async {
        final fakeIconA = Uint8List.fromList(<int>[1, 2, 3, 4]);
        final fakeIconB = Uint8List.fromList(<int>[5, 6, 7, 8]);
        final service = _FakeNativeLauncherService(
          installedApps: const <AppEntry>[
            AppEntry(
              packageName: 'com.example.phone',
              activityName: 'Main',
              label: 'Phone',
              isSystemApp: true,
              isAdaptiveIcon: true,
              firstInstallTime: 0,
            ),
            AppEntry(
              packageName: 'com.example.camera',
              activityName: 'Main',
              label: 'Camera',
              isSystemApp: true,
              isAdaptiveIcon: true,
              firstInstallTime: 0,
            ),
          ],
          iconsByPackage: <String, Uint8List>{
            'com.example.phone': fakeIconA,
            'com.example.camera': fakeIconB,
          },
        );

        final controller = LauncherController(service: service);
        final phoneIcon = controller.iconListenableFor('com.example.phone');
        final cameraIcon = controller.iconListenableFor('com.example.camera');

        var globalNotifications = 0;
        var phoneIconNotifications = 0;
        var cameraIconNotifications = 0;

        controller.addListener(() => globalNotifications++);
        phoneIcon.addListener(() => phoneIconNotifications++);
        cameraIcon.addListener(() => cameraIconNotifications++);

        await controller.initialize();
        // Let background icon preload microtasks finish.
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        // initialize() notifies twice (loading=true, loading=false), NOT for icon batches.
        expect(globalNotifications, 2);
        expect(phoneIconNotifications, 1);
        expect(cameraIconNotifications, 1);
        expect(phoneIcon.value, fakeIconA);
        expect(cameraIcon.value, fakeIconB);
        expect(controller.iconFor('com.example.phone'), fakeIconA);

        controller.dispose();
      },
    );

    test('switches locale, reloads icons on iconStyle change, and resets to defaults', () async {
      final monoBytes = Uint8List.fromList(<int>[10, 20, 30]);
      final colorBytes = Uint8List.fromList(<int>[40, 50, 60]);
      final service = _FakeNativeLauncherService(
        installedApps: const <AppEntry>[
          AppEntry(
            packageName: 'com.android.dialer',
            activityName: 'Main',
            label: 'Phone',
            isSystemApp: true,
            isAdaptiveIcon: true,
            firstInstallTime: 0,
          ),
        ],
        iconsByStyleAndPackage: <String, Map<String, Uint8List>>{
          'pixelMono': <String, Uint8List>{'com.android.dialer': monoBytes},
          'pixelColor': <String, Uint8List>{'com.android.dialer': colorBytes},
        },
      );

      final controller = LauncherController(service: service);
      final dialerIcon = controller.iconListenableFor('com.android.dialer');

      await controller.initialize();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(controller.strings.locale, AppLocale.en);
      expect(controller.settings.solidCanvas, isTrue);
      expect(controller.settings.iconStyle, IconStyle.pixelMono);
      expect(dialerIcon.value, monoBytes);
      expect(service.requestedIconStyles, contains('pixelMono'));
      expect(service.requestedGridSizes.last, 20);

      await controller.updateSettings(
        controller.settings.copyWith(
          locale: AppLocale.tr,
          solidCanvas: false,
          iconStyle: IconStyle.pixelColor,
          pixelGridSize: 16,
          drawerLayout: DrawerLayout.list,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(controller.strings.locale, AppLocale.tr);
      expect(controller.settings.solidCanvas, isFalse);
      expect(controller.settings.iconStyle, IconStyle.pixelColor);
      expect(controller.settings.pixelGridSize, 16);
      expect(dialerIcon.value, colorBytes);
      expect(service.requestedIconStyles.last, 'pixelColor');
      expect(service.requestedGridSizes.last, 16);

      // Changing only pixelGridSize triggers an in-place icon reload.
      final callsBeforeGridChange = service.requestedGridSizes.length;
      await controller.updateSettings(
        controller.settings.copyWith(pixelGridSize: 24),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(service.requestedGridSizes.length, callsBeforeGridChange + 1);
      expect(service.requestedGridSizes.last, 24);

      await controller.resetSettings();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(controller.strings.locale, AppLocale.en);
      expect(controller.settings.themeMode, ThemeMode.dark);
      expect(controller.settings.solidCanvas, isTrue);
      expect(controller.settings.iconStyle, IconStyle.pixelMono);
      expect(controller.settings.pixelGridSize, 20);
      expect(controller.settings.drawerLayout, DrawerLayout.grid);
      expect(controller.settings.dockPackages, <String>['com.android.dialer']);
      expect(dialerIcon.value, monoBytes);
      expect(service.savedPrefs, isNotNull);

      controller.dispose();
    });

    test('supports custom labels, dock reorder, sorting, quick note, and JSON backup', () async {
      final service = _FakeNativeLauncherService(
        installedApps: const <AppEntry>[
          AppEntry(
            packageName: 'com.app.alpha',
            activityName: 'Main',
            label: 'Alpha',
            isSystemApp: false,
            isAdaptiveIcon: true,
            firstInstallTime: 100,
          ),
          AppEntry(
            packageName: 'com.app.beta',
            activityName: 'Main',
            label: 'Beta',
            isSystemApp: false,
            isAdaptiveIcon: true,
            firstInstallTime: 300,
          ),
          AppEntry(
            packageName: 'com.app.gamma',
            activityName: 'Main',
            label: 'Gamma',
            isSystemApp: false,
            isAdaptiveIcon: true,
            firstInstallTime: 200,
          ),
        ],
      );
      final controller = LauncherController(service: service);
      await controller.initialize();

      // Reorder dock apps.
      expect(controller.settings.dockPackages.first, 'com.app.alpha');
      await controller.moveInDock('com.app.alpha', 1);
      expect(controller.settings.dockPackages[1], 'com.app.alpha');

      // Rename and verify display label + alphabetical re-sort.
      await controller.setCustomLabel('com.app.gamma', 'AAA');
      expect(controller.visibleDrawerApps.first.packageName, 'com.app.gamma');
      expect(
        controller.displayLabelFor(controller.visibleDrawerApps.first),
        'AAA',
      );

      // Sort by newest install time.
      await controller.updateSettings(
        controller.settings.copyWith(drawerSortOrder: DrawerSortOrder.newest),
      );
      expect(controller.visibleDrawerApps.first.packageName, 'com.app.beta');

      // Focus note + JSON export/import round-trip.
      await controller.setQuickNote('Ship v1.1');
      final backup = controller.exportSettingsJson();
      await controller.resetSettings();
      expect(controller.settings.quickNote, '');
      expect(await controller.importSettingsJson('not json'), isFalse);
      expect(await controller.importSettingsJson(backup), isTrue);
      expect(controller.settings.quickNote, 'Ship v1.1');
      expect(controller.customLabelFor('com.app.gamma'), 'AAA');

      controller.dispose();
    });
  });

  group('Widget smoke tests', () {
    testWidgets('renders pure black home screen, opens drawer without autofocus, and toggles Settings', (
      tester,
    ) async {
      final service = _FakeNativeLauncherService(
        installedApps: const <AppEntry>[
          AppEntry(
            packageName: 'com.android.dialer',
            activityName: 'Main',
            label: 'Phone',
            isSystemApp: true,
            isAdaptiveIcon: true,
            firstInstallTime: 0,
          ),
          AppEntry(
            packageName: 'com.android.settings',
            activityName: 'Main',
            label: 'Settings',
            isSystemApp: true,
            isAdaptiveIcon: true,
            firstInstallTime: 0,
          ),
        ],
      );
      final controller = LauncherController(service: service);
      await controller.initialize();
      await tester.pumpWidget(OmonLauncherApp(controller: controller));
      await tester.pumpAndSettle();

      // Home screen renders English search bar on pure black canvas.
      expect(find.text('SEARCH APPS'), findsWidgets);
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, const Color(0xFF000000));

      // Open drawer via swipe-up chevron and verify TextField is NOT focused.
      await tester.tap(find.byIcon(Icons.keyboard_arrow_up_sharp));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('[2]'), findsOneWidget);
      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.autofocus, isFalse);
      expect(textField.focusNode?.hasFocus, isFalse);

      // Open Settings via tune icon in drawer and confirm English pixel grid options render.
      await tester.tap(find.byIcon(Icons.tune_sharp).last);
      await tester.pumpAndSettle();
      expect(find.text('SETTINGS'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('PIXEL B&W'), 200);
      expect(find.text('PIXEL B&W'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('16PX'), 120);
      expect(find.text('16PX'), findsOneWidget);
      expect(find.text('20PX'), findsOneWidget);
      expect(find.text('24PX'), findsOneWidget);

      // Scroll back up to Language and switch to Turkish live inside Settings.
      await tester.scrollUntilVisible(find.text('TÜRKÇE'), -200);
      await tester.tap(find.text('TÜRKÇE'));
      await tester.pumpAndSettle();
      expect(find.text('AYARLAR'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('PİKSEL S/B'), 200);
      expect(find.text('PİKSEL S/B'), findsOneWidget);

      // Unmount tree before disposing controller.
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    });
  });
}

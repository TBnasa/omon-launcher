import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/app_entry.dart';
import '../models/launcher_settings.dart';
import '../state/launcher_controller.dart';
import '../theme/omon_theme.dart';

/// Sharp-edged pixel brutalist monochrome settings screen for Omon Launcher.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final LauncherController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final settings = controller.settings;
        final strings = controller.strings;
        final systemInfo = controller.systemInfo;
        final hiddenApps = controller.hiddenApps;
        final locale = settings.locale;

        return Scaffold(
          backgroundColor: colorScheme.surface,
          appBar: AppBar(
            backgroundColor: colorScheme.surface,
            foregroundColor: colorScheme.onSurface,
            elevation: 0,
            scrolledUnderElevation: 0,
            titleSpacing: 0,
            shape: Border(
              bottom: BorderSide(
                color: colorScheme.onSurface,
                width: OmonTheme.borderWidth,
              ),
            ),
            title: Text(
              _upper(strings.settings, locale),
              style: theme.textTheme.titleLarge,
            ),
          ),
          body: SafeArea(
            top: false,
            child: CustomScrollView(
              slivers: <Widget>[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate(<Widget>[
                      // Default launcher status banner
                      _DefaultLauncherBanner(
                        isDefault: systemInfo.isDefaultLauncher,
                        title: systemInfo.isDefaultLauncher
                            ? strings.defaultLauncherActive
                            : strings.setAsDefaultLauncher,
                        subtitle: systemInfo.isDefaultLauncher
                            ? strings.defaultLauncherSubtitleActive
                            : strings.defaultLauncherSubtitleInactive,
                        actionLabel: _upper(
                          systemInfo.isDefaultLauncher
                              ? strings.change
                              : strings.select,
                          locale,
                        ),
                        onPressed: controller.openHomeSettings,
                      ),
                      const SizedBox(height: 24),

                      // [01] LANGUAGE
                      _SectionHeader(
                        index: '01',
                        title: _upper(strings.sectionLanguage, locale),
                      ),
                      _BrutalistBlock(
                        children: <Widget>[
                          _ControlGroup(
                            label: strings.languageLabel,
                            child: _BrutalistSegmentedControl<AppLocale>(
                              value: settings.locale,
                              options: <_SegmentOption<AppLocale>>[
                                _SegmentOption<AppLocale>(
                                  value: AppLocale.en,
                                  label: _upper(strings.english, AppLocale.en),
                                ),
                                _SegmentOption<AppLocale>(
                                  value: AppLocale.tr,
                                  label: _upper(strings.turkish, AppLocale.tr),
                                ),
                              ],
                              onChanged: (nextLocale) {
                                controller.updateSettings(
                                  settings.copyWith(locale: nextLocale),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // [02] APPEARANCE
                      _SectionHeader(
                        index: '02',
                        title: _upper(strings.sectionAppearance, locale),
                      ),
                      _BrutalistBlock(
                        children: <Widget>[
                          _ControlGroup(
                            label: strings.themeMode,
                            child: _BrutalistSegmentedControl<ThemeMode>(
                              value: settings.themeMode,
                              options: <_SegmentOption<ThemeMode>>[
                                _SegmentOption<ThemeMode>(
                                  value: ThemeMode.dark,
                                  label: _upper(strings.themeDark, locale),
                                ),
                                _SegmentOption<ThemeMode>(
                                  value: ThemeMode.light,
                                  label: _upper(strings.themeLight, locale),
                                ),
                                _SegmentOption<ThemeMode>(
                                  value: ThemeMode.system,
                                  label: _upper(strings.themeSystem, locale),
                                ),
                              ],
                              onChanged: (mode) {
                                controller.updateSettings(
                                  settings.copyWith(themeMode: mode),
                                );
                              },
                            ),
                          ),
                          const _HairlineDivider(),
                          _BrutalistToggleRow(
                            title: strings.solidCanvasTitle,
                            subtitle: strings.solidCanvasSubtitle,
                            value: settings.solidCanvas,
                            onChanged: (value) {
                              controller.updateSettings(
                                settings.copyWith(solidCanvas: value),
                              );
                            },
                          ),
                          const _HairlineDivider(),
                          _WallpaperDimSliderRow(
                            title: strings.wallpaperDimTitle,
                            value: settings.wallpaperDim,
                            enabled: !settings.solidCanvas,
                            onChanged: (value) {
                              controller.updateSettings(
                                settings.copyWith(wallpaperDim: value),
                              );
                            },
                          ),
                          const _HairlineDivider(),
                          _ControlGroup(
                            label: strings.iconStyleTitle,
                            child: _BrutalistSegmentedControl<IconStyle>(
                              value: settings.iconStyle,
                              options: <_SegmentOption<IconStyle>>[
                                _SegmentOption<IconStyle>(
                                  value: IconStyle.pixelMono,
                                  label: _upper(
                                    strings.iconStylePixelMono,
                                    locale,
                                  ),
                                ),
                                _SegmentOption<IconStyle>(
                                  value: IconStyle.pixelColor,
                                  label: _upper(
                                    strings.iconStylePixelColor,
                                    locale,
                                  ),
                                ),
                                _SegmentOption<IconStyle>(
                                  value: IconStyle.original,
                                  label: _upper(
                                    strings.iconStyleOriginal,
                                    locale,
                                  ),
                                ),
                              ],
                              onChanged: (style) {
                                controller.updateSettings(
                                  settings.copyWith(iconStyle: style),
                                );
                              },
                            ),
                          ),
                          const _HairlineDivider(),
                          _ControlGroup(
                            label: strings.pixelGridTitle,
                            enabled: settings.iconStyle != IconStyle.original,
                            child: _BrutalistSegmentedControl<int>(
                              value: settings.pixelGridSize,
                              enabled: settings.iconStyle != IconStyle.original,
                              options: const <_SegmentOption<int>>[
                                _SegmentOption<int>(value: 16, label: '16PX'),
                                _SegmentOption<int>(value: 20, label: '20PX'),
                                _SegmentOption<int>(value: 24, label: '24PX'),
                              ],
                              onChanged: (gridSize) {
                                controller.updateSettings(
                                  settings.copyWith(pixelGridSize: gridSize),
                                );
                              },
                            ),
                          ),
                          const _HairlineDivider(),
                          _BrutalistToggleRow(
                            title: strings.showBordersTitle,
                            subtitle: strings.showBordersSubtitle,
                            value: settings.showBorders,
                            onChanged: (value) {
                              controller.updateSettings(
                                settings.copyWith(showBorders: value),
                              );
                            },
                          ),
                          const _HairlineDivider(),
                          _BrutalistActionRow(
                            icon: Icons.wallpaper_sharp,
                            title: strings.wallpaperPickerTitle,
                            subtitle: strings.wallpaperPickerSubtitle,
                            onTap: controller.openWallpaperPicker,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // [03] HOME & GESTURES
                      _SectionHeader(
                        index: '03',
                        title: _upper(strings.sectionHomeAndGestures, locale),
                      ),
                      _BrutalistBlock(
                        children: <Widget>[
                          _BrutalistToggleRow(
                            title: strings.atAGlanceTitle,
                            subtitle: strings.atAGlanceSubtitle,
                            value: settings.showAtAGlance,
                            onChanged: (value) {
                              controller.updateSettings(
                                settings.copyWith(showAtAGlance: value),
                              );
                            },
                          ),
                          const _HairlineDivider(),
                          _BrutalistToggleRow(
                            title: strings.clock24hTitle,
                            value: settings.use24HourClock,
                            onChanged: (value) {
                              controller.updateSettings(
                                settings.copyWith(use24HourClock: value),
                              );
                            },
                          ),
                          const _HairlineDivider(),
                          _BrutalistToggleRow(
                            title: strings.showBatteryTitle,
                            value: settings.showBattery,
                            onChanged: (value) {
                              controller.updateSettings(
                                settings.copyWith(showBattery: value),
                              );
                            },
                          ),
                          const _HairlineDivider(),
                          _BrutalistToggleRow(
                            title: strings.systemStatsTitle,
                            subtitle: strings.systemStatsSubtitle,
                            value: settings.showSystemStats,
                            onChanged: (value) {
                              controller.updateSettings(
                                settings.copyWith(showSystemStats: value),
                              );
                            },
                          ),
                          const _HairlineDivider(),
                          _BrutalistToggleRow(
                            title: strings.quickNoteTitle,
                            subtitle: strings.quickNoteSubtitle,
                            value: settings.showQuickNote,
                            onChanged: (value) {
                              controller.updateSettings(
                                settings.copyWith(showQuickNote: value),
                              );
                            },
                          ),
                          const _HairlineDivider(),
                          _BrutalistToggleRow(
                            title: strings.searchBarTitle,
                            subtitle: strings.searchBarSubtitle,
                            value: settings.showSearchPill,
                            onChanged: (value) {
                              controller.updateSettings(
                                settings.copyWith(showSearchPill: value),
                              );
                            },
                          ),
                          const _HairlineDivider(),
                          _BrutalistToggleRow(
                            title: strings.homeLabelsTitle,
                            value: settings.showHomeLabels,
                            onChanged: (value) {
                              controller.updateSettings(
                                settings.copyWith(showHomeLabels: value),
                              );
                            },
                          ),
                          const _HairlineDivider(),
                          _BrutalistToggleRow(
                            title: strings.showDockTitle,
                            value: settings.showDock,
                            onChanged: (value) {
                              controller.updateSettings(
                                settings.copyWith(showDock: value),
                              );
                            },
                          ),
                          const _HairlineDivider(),
                          _ControlGroup(
                            label: strings.dockSlotsTitle,
                            enabled: settings.showDock,
                            child: _BrutalistSegmentedControl<int>(
                              value: settings.dockSlots,
                              enabled: settings.showDock,
                              options: const <_SegmentOption<int>>[
                                _SegmentOption<int>(value: 4, label: '4'),
                                _SegmentOption<int>(value: 5, label: '5'),
                              ],
                              onChanged: (slots) {
                                controller.updateSettings(
                                  settings.copyWith(dockSlots: slots),
                                );
                              },
                            ),
                          ),
                          const _HairlineDivider(),
                          _ControlGroup(
                            label: strings.doubleTapTitle,
                            child: _BrutalistOptionGrid<GestureAction>(
                              value: settings.doubleTapAction,
                              options: _gestureOptions(
                                strings,
                                locale,
                                const <GestureAction>[
                                  GestureAction.none,
                                  GestureAction.search,
                                  GestureAction.notifications,
                                  GestureAction.settings,
                                ],
                              ),
                              onChanged: (action) {
                                controller.updateSettings(
                                  settings.copyWith(doubleTapAction: action),
                                );
                              },
                            ),
                          ),
                          const _HairlineDivider(),
                          _ControlGroup(
                            label: strings.swipeDownTitle,
                            child: _BrutalistOptionGrid<GestureAction>(
                              value: settings.swipeDownAction,
                              options: _gestureOptions(
                                strings,
                                locale,
                                const <GestureAction>[
                                  GestureAction.notifications,
                                  GestureAction.search,
                                  GestureAction.none,
                                  GestureAction.settings,
                                ],
                              ),
                              onChanged: (action) {
                                controller.updateSettings(
                                  settings.copyWith(swipeDownAction: action),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // [04] APP DRAWER
                      _SectionHeader(
                        index: '04',
                        title: _upper(strings.sectionDrawer, locale),
                      ),
                      _BrutalistBlock(
                        children: <Widget>[
                          _ControlGroup(
                            label: strings.drawerLayoutTitle,
                            child: _BrutalistSegmentedControl<DrawerLayout>(
                              value: settings.drawerLayout,
                              options: <_SegmentOption<DrawerLayout>>[
                                _SegmentOption<DrawerLayout>(
                                  value: DrawerLayout.grid,
                                  label: _upper(strings.layoutGrid, locale),
                                ),
                                _SegmentOption<DrawerLayout>(
                                  value: DrawerLayout.list,
                                  label: _upper(strings.layoutList, locale),
                                ),
                              ],
                              onChanged: (layout) {
                                controller.updateSettings(
                                  settings.copyWith(drawerLayout: layout),
                                );
                              },
                            ),
                          ),
                          const _HairlineDivider(),
                          _ControlGroup(
                            label: strings.drawerSortTitle,
                            child: _BrutalistSegmentedControl<DrawerSortOrder>(
                              value: settings.drawerSortOrder,
                              options: <_SegmentOption<DrawerSortOrder>>[
                                _SegmentOption<DrawerSortOrder>(
                                  value: DrawerSortOrder.alphabetical,
                                  label: _upper(strings.sortAlpha, locale),
                                ),
                                _SegmentOption<DrawerSortOrder>(
                                  value: DrawerSortOrder.mostUsed,
                                  label: _upper(strings.sortMostUsed, locale),
                                ),
                                _SegmentOption<DrawerSortOrder>(
                                  value: DrawerSortOrder.newest,
                                  label: _upper(strings.sortNewest, locale),
                                ),
                              ],
                              onChanged: (order) {
                                controller.updateSettings(
                                  settings.copyWith(drawerSortOrder: order),
                                );
                              },
                            ),
                          ),
                          const _HairlineDivider(),
                          _ControlGroup(
                            label: strings.drawerColumnsTitle,
                            enabled: settings.drawerLayout == DrawerLayout.grid,
                            child: _BrutalistSegmentedControl<int>(
                              value: settings.drawerColumns,
                              enabled:
                                  settings.drawerLayout == DrawerLayout.grid,
                              options: const <_SegmentOption<int>>[
                                _SegmentOption<int>(value: 3, label: '3'),
                                _SegmentOption<int>(value: 4, label: '4'),
                                _SegmentOption<int>(value: 5, label: '5'),
                              ],
                              onChanged: (columns) {
                                controller.updateSettings(
                                  settings.copyWith(drawerColumns: columns),
                                );
                              },
                            ),
                          ),
                          const _HairlineDivider(),
                          _ControlGroup(
                            label: strings.iconSizeTitle,
                            child: _BrutalistSegmentedControl<IconSizePreset>(
                              value: settings.iconSizePreset,
                              options: <_SegmentOption<IconSizePreset>>[
                                _SegmentOption<IconSizePreset>(
                                  value: IconSizePreset.compact,
                                  label: _upper(strings.sizeCompact, locale),
                                ),
                                _SegmentOption<IconSizePreset>(
                                  value: IconSizePreset.medium,
                                  label: _upper(strings.sizeMedium, locale),
                                ),
                                _SegmentOption<IconSizePreset>(
                                  value: IconSizePreset.large,
                                  label: _upper(strings.sizeLarge, locale),
                                ),
                              ],
                              onChanged: (preset) {
                                controller.updateSettings(
                                  settings.copyWith(iconSizePreset: preset),
                                );
                              },
                            ),
                          ),
                          const _HairlineDivider(),
                          _BrutalistToggleRow(
                            title: strings.drawerLabelsTitle,
                            value: settings.showDrawerLabels,
                            onChanged: (value) {
                              controller.updateSettings(
                                settings.copyWith(showDrawerLabels: value),
                              );
                            },
                          ),
                          const _HairlineDivider(),
                          _BrutalistToggleRow(
                            title: strings.recentAppsTitle,
                            value: settings.showRecentApps,
                            onChanged: (value) {
                              controller.updateSettings(
                                settings.copyWith(showRecentApps: value),
                              );
                            },
                          ),
                          const _HairlineDivider(),
                          _BrutalistToggleRow(
                            title: strings.alphabetIndexTitle,
                            value: settings.showAlphabetIndex,
                            onChanged: (value) {
                              controller.updateSettings(
                                settings.copyWith(showAlphabetIndex: value),
                              );
                            },
                          ),
                          const _HairlineDivider(),
                          _BrutalistToggleRow(
                            title: strings.autoFocusSearchTitle,
                            value: settings.autoFocusSearch,
                            onChanged: (value) {
                              controller.updateSettings(
                                settings.copyWith(autoFocusSearch: value),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // [05] HIDDEN APPS
                      _SectionHeader(
                        index: '05',
                        title: _upper(
                          strings.sectionHiddenApps(hiddenApps.length),
                          locale,
                        ),
                      ),
                      _BrutalistBlock(
                        children: hiddenApps.isEmpty
                            ? <Widget>[
                                Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        strings.noHiddenApps,
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        strings.hiddenAppsHint,
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ]
                            : _buildHiddenAppRows(
                                hiddenApps: hiddenApps,
                                unhideLabel: _upper(strings.unhide, locale),
                              ),
                      ),
                      const SizedBox(height: 24),

                      // [06] SYSTEM & ABOUT
                      _SectionHeader(
                        index: '06',
                        title:
                            '${_upper(strings.sectionSystem, locale)} & ${_upper(strings.sectionAbout, locale)}',
                      ),
                      _BrutalistBlock(
                        children: <Widget>[
                          _BrutalistActionRow(
                            icon: Icons.copy_sharp,
                            title: strings.exportBackupTitle,
                            subtitle: strings.exportBackupSubtitle,
                            onTap: () => _handleExportBackup(context),
                          ),
                          const _HairlineDivider(),
                          _BrutalistActionRow(
                            icon: Icons.content_paste_sharp,
                            title: strings.importBackupTitle,
                            subtitle: strings.importBackupSubtitle,
                            onTap: () => _handleImportBackup(context),
                          ),
                          const _HairlineDivider(),
                          _BrutalistActionRow(
                            icon: Icons.restart_alt_sharp,
                            title: strings.resetSettingsTitle,
                            subtitle: strings.resetSettingsSubtitle,
                            onTap: () => _handleResetSettings(context),
                          ),
                          const _HairlineDivider(),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Container(
                                  width: 34,
                                  height: 34,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: colorScheme.onSurface,
                                    borderRadius: BorderRadius.zero,
                                  ),
                                  child: Icon(
                                    Icons.grid_view_sharp,
                                    size: 18,
                                    color: colorScheme.surface,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        _upper(strings.appTitle, locale),
                                        style: theme.textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        strings.aboutSubtitle,
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildHiddenAppRows({
    required List<AppEntry> hiddenApps,
    required String unhideLabel,
  }) {
    final rows = <Widget>[];
    for (var i = 0; i < hiddenApps.length; i++) {
      if (i > 0) {
        rows.add(const _HairlineDivider());
      }
      final app = hiddenApps[i];
      rows.add(
        _HiddenAppRow(
          app: app,
          controller: controller,
          unhideLabel: unhideLabel,
          onUnhide: () => controller.toggleHiddenApp(app.packageName),
        ),
      );
    }
    return rows;
  }

  Future<void> _handleExportBackup(BuildContext context) async {
    await Clipboard.setData(
      ClipboardData(text: controller.exportSettingsJson()),
    );
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(controller.strings.backupCopiedSnackbar),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleImportBackup(BuildContext context) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final ok = await controller.importSettingsJson(data?.text ?? '');
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? controller.strings.backupImportedSnackbar
              : controller.strings.backupInvalidSnackbar,
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleResetSettings(BuildContext context) async {
    await controller.resetSettings();
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(controller.strings.resetDoneSnackbar),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  static List<_SegmentOption<GestureAction>> _gestureOptions(
    AppStrings strings,
    AppLocale locale,
    List<GestureAction> order,
  ) {
    return order
        .map(
          (action) => _SegmentOption<GestureAction>(
            value: action,
            label: _upper(_gestureLabel(strings, action), locale),
          ),
        )
        .toList(growable: false);
  }

  static String _gestureLabel(AppStrings strings, GestureAction action) {
    return switch (action) {
      GestureAction.none => strings.gestureNone,
      GestureAction.notifications => strings.gestureNotifications,
      GestureAction.search => strings.gestureSearch,
      GestureAction.settings => strings.gestureSettings,
    };
  }

  /// Locale-aware uppercase transform delegated to [OmonTheme.upper].
  static String _upper(String input, AppLocale locale) {
    return OmonTheme.upper(input, turkish: locale == AppLocale.tr);
  }
}

class _DefaultLauncherBanner extends StatelessWidget {
  const _DefaultLauncherBanner({
    required this.isDefault,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onPressed,
  });

  final bool isDefault;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bgColor = colorScheme.surface;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.zero,
        border: Border.all(
          color: colorScheme.onSurface,
          width: OmonTheme.borderWidth,
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isDefault ? colorScheme.onSurface : Colors.transparent,
                  borderRadius: BorderRadius.zero,
                  border: Border.all(
                    color: colorScheme.onSurface,
                    width: OmonTheme.borderWidth,
                  ),
                ),
                child: Icon(
                  isDefault ? Icons.check_sharp : Icons.home_sharp,
                  size: 18,
                  color: isDefault
                      ? colorScheme.surface
                      : colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 3),
                    Text(subtitle, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: _BrutalistButton(
              label: actionLabel,
              inverted: true,
              onPressed: onPressed,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.index, required this.title});

  final String index;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            color: colorScheme.onSurface,
            child: Text(
              '[$index]',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.surface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrutalistBlock extends StatelessWidget {
  const _BrutalistBlock({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.zero,
        border: Border.all(
          color: colorScheme.onSurface,
          width: OmonTheme.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _HairlineDivider extends StatelessWidget {
  const _HairlineDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: OmonTheme.thinBorderWidth,
      color: Theme.of(context).colorScheme.outlineVariant,
    );
  }
}

class _ControlGroup extends StatelessWidget {
  const _ControlGroup({
    required this.label,
    required this.child,
    this.enabled = true,
  });

  final String label;
  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Opacity(
      opacity: enabled ? 1.0 : 0.4,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(label, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _SegmentOption<T> {
  const _SegmentOption({required this.value, required this.label});

  final T value;
  final String label;
}

class _BrutalistSegmentedControl<T> extends StatelessWidget {
  const _BrutalistSegmentedControl({
    required this.value,
    required this.options,
    required this.onChanged,
    this.enabled = true,
  });

  final T value;
  final List<_SegmentOption<T>> options;
  final ValueChanged<T> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.zero,
        border: Border.all(
          color: colorScheme.onSurface,
          width: OmonTheme.borderWidth,
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (var i = 0; i < options.length; i++) ...<Widget>[
              if (i > 0)
                Container(
                  width: OmonTheme.borderWidth,
                  color: colorScheme.onSurface,
                ),
              Expanded(
                child: _SegmentCell(
                  label: options[i].label,
                  selected: options[i].value == value,
                  enabled: enabled,
                  onTap: () => onChanged(options[i].value),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Crisp 2x2 grid selector for 4-option gesture controls so labels stay legible
/// even under large system font scaling.
class _BrutalistOptionGrid<T> extends StatelessWidget {
  const _BrutalistOptionGrid({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final List<_SegmentOption<T>> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final rows = <List<_SegmentOption<T>>>[];
    for (var i = 0; i < options.length; i += 2) {
      final end = (i + 2 < options.length) ? i + 2 : options.length;
      rows.add(options.sublist(i, end));
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.zero,
        border: Border.all(
          color: colorScheme.onSurface,
          width: OmonTheme.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var r = 0; r < rows.length; r++) ...<Widget>[
            if (r > 0)
              Container(
                height: OmonTheme.borderWidth,
                color: colorScheme.onSurface,
              ),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (var c = 0; c < rows[r].length; c++) ...<Widget>[
                    if (c > 0)
                      Container(
                        width: OmonTheme.borderWidth,
                        color: colorScheme.onSurface,
                      ),
                    Expanded(
                      child: _SegmentCell(
                        label: rows[r][c].label,
                        selected: rows[r][c].value == value,
                        enabled: true,
                        onTap: () => onChanged(rows[r][c].value),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SegmentCell extends StatelessWidget {
  const _SegmentCell({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bgColor = selected ? colorScheme.onSurface : colorScheme.surface;
    final fgColor = selected ? colorScheme.surface : colorScheme.onSurface;

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.zero,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.zero,
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: fgColor,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BrutalistToggleRow extends StatelessWidget {
  const _BrutalistToggleRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      toggled: value,
      label: title,
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: theme.textTheme.bodyLarge),
                    if (subtitle != null) ...<Widget>[
                      const SizedBox(height: 3),
                      Text(subtitle!, style: theme.textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 14),
              _BrutalistSwitch(value: value),
            ],
          ),
        ),
      ),
    );
  }
}

/// Crisp 90-degree square monochrome toggle switch (zero pill rounding).
class _BrutalistSwitch extends StatelessWidget {
  const _BrutalistSwitch({required this.value});

  final bool value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      width: 46,
      height: 26,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: value ? colorScheme.onSurface : colorScheme.surface,
        borderRadius: BorderRadius.zero,
        border: Border.all(
          color: colorScheme.onSurface,
          width: OmonTheme.borderWidth,
        ),
      ),
      alignment: value ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        width: 16,
        height: 16,
        color: value ? colorScheme.surface : colorScheme.onSurface,
      ),
    );
  }
}

class _WallpaperDimSliderRow extends StatelessWidget {
  const _WallpaperDimSliderRow({
    required this.title,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String title;
  final double value;
  final bool enabled;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final pct = '${(value * 100).round()}%';

    return Opacity(
      opacity: enabled ? 1.0 : 0.4,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(child: Text(title, style: theme.textTheme.bodyLarge)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: enabled
                        ? colorScheme.onSurface
                        : Colors.transparent,
                    borderRadius: BorderRadius.zero,
                    border: Border.all(
                      color: colorScheme.onSurface,
                      width: OmonTheme.thinBorderWidth,
                    ),
                  ),
                  child: Text(
                    pct,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: enabled
                          ? colorScheme.surface
                          : colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SliderTheme(
              data: theme.sliderTheme.copyWith(
                disabledActiveTrackColor: colorScheme.outline,
                disabledInactiveTrackColor: colorScheme.outlineVariant,
                disabledThumbColor: colorScheme.outline,
              ),
              child: Slider(
                value: value.clamp(0.0, 0.85),
                min: 0.0,
                max: 0.85,
                divisions: 17,
                onChanged: enabled ? onChanged : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrutalistActionRow extends StatelessWidget {
  const _BrutalistActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 20, color: colorScheme.onSurface),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 3),
                  Text(subtitle, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.arrow_forward_sharp,
              size: 18,
              color: colorScheme.onSurface,
            ),
          ],
        ),
      ),
    );
  }
}

class _HiddenAppRow extends StatelessWidget {
  const _HiddenAppRow({
    required this.app,
    required this.controller,
    required this.unhideLabel,
    required this.onUnhide,
  });

  final AppEntry app;
  final LauncherController controller;
  final String unhideLabel;
  final VoidCallback onUnhide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: <Widget>[
          ValueListenableBuilder<Uint8List?>(
            valueListenable: controller.iconListenableFor(app.packageName),
            builder: (context, iconBytes, _) {
              Widget iconWidget;
              if (iconBytes != null) {
                iconWidget = Image.memory(
                  iconBytes,
                  width: 34,
                  height: 34,
                  cacheWidth: 120,
                  cacheHeight: 120,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.none,
                );
              } else {
                final initial = app.label.isNotEmpty
                    ? app.label[0].toUpperCase()
                    : '?';
                iconWidget = Center(
                  child: Text(
                    initial,
                    style: theme.textTheme.titleMedium,
                  ),
                );
              }

              return Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.zero,
                  border: Border.all(
                    color: colorScheme.onSurface,
                    width: OmonTheme.thinBorderWidth,
                  ),
                ),
                clipBehavior: Clip.hardEdge,
                child: iconWidget,
              );
            },
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              controller.displayLabelFor(app),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyLarge,
            ),
          ),
          const SizedBox(width: 8),
          _BrutalistButton(
            label: unhideLabel,
            inverted: false,
            onPressed: onUnhide,
          ),
        ],
      ),
    );
  }
}

class _BrutalistButton extends StatelessWidget {
  const _BrutalistButton({
    required this.label,
    required this.inverted,
    required this.onPressed,
  });

  final String label;
  final bool inverted;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bgColor = inverted ? colorScheme.onSurface : colorScheme.surface;
    final fgColor = inverted ? colorScheme.surface : colorScheme.onSurface;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.zero,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.zero,
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.zero,
            border: Border.all(
              color: colorScheme.onSurface,
              width: OmonTheme.borderWidth,
            ),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: fgColor,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ),
    );
  }
}

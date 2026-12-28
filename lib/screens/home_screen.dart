import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/app_entry.dart';
import '../models/launcher_settings.dart';
import '../state/launcher_controller.dart';
import '../theme/omon_theme.dart';
import '../widgets/app_action_sheet.dart';
import '../widgets/app_drawer_sheet.dart';
import '../widgets/app_icon_tile.dart';
import '../widgets/at_a_glance_header.dart';
import 'settings_screen.dart';

/// Primary launcher home screen with GPU-composited drawer transitions.
///
/// Performance architecture:
/// - `_drawerController` is NEVER merged into the top-level `ListenableBuilder`.
/// - Home and Drawer each sit inside their own `RepaintBoundary`.
/// - Drawer drag drives `SlideTransition`, `FadeTransition`, and `ScaleTransition`
///   directly on the compositor with zero widget rebuilds per frame.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final LauncherController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drawerController;
  late final Animation<double> _homeFadeAnimation;
  late final Animation<double> _homeScaleAnimation;
  late final Animation<Offset> _drawerSlideAnimation;
  late final Animation<double> _drawerFadeAnimation;

  // Threshold notifiers flip only once per open/close crossing (never per frame).
  final ValueNotifier<bool> _drawerVisible = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _homePointerBlocked = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _drawerPastMidpoint = ValueNotifier<bool>(false);

  final FocusNode _searchFocusNode = FocusNode();
  final TextEditingController _searchController = TextEditingController();

  late final Widget _cachedDrawerTransition;

  int _lastHomePressTick = 0;
  double _downwardDragAccum = 0;
  bool _swipeDownTriggered = false;
  bool _homeDragStartedClosed = false;

  void _dismissKeyboard() {
    if (_searchFocusNode.hasFocus) {
      _searchFocusNode.unfocus();
    }
    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  void initState() {
    super.initState();
    _drawerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      reverseDuration: const Duration(milliseconds: 200),
    )..addListener(_syncDrawerThresholds);

    _homeFadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _drawerController,
        curve: const Interval(0.0, 0.72, curve: Curves.easeOut),
      ),
    );
    _homeScaleAnimation = Tween<double>(begin: 1.0, end: 0.965).animate(
      CurvedAnimation(parent: _drawerController, curve: Curves.easeOut),
    );
    _drawerSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _drawerController, curve: Curves.easeOutCubic),
    );
    _drawerFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _drawerController,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
      ),
    );

    // Pre-built GPU-composited drawer subtree; never reconstructed on drag ticks.
    _cachedDrawerTransition = SlideTransition(
      position: _drawerSlideAnimation,
      child: FadeTransition(
        opacity: _drawerFadeAnimation,
        child: RepaintBoundary(
          child: AppDrawerSheet(
            controller: widget.controller,
            searchFocusNode: _searchFocusNode,
            searchController: _searchController,
            onRequestClose: _closeDrawer,
            onOpenSettings: _openSettings,
            onDragUpdate: _handleDrawerDragUpdate,
            onDragEnd: _handleDrawerDragEnd,
          ),
        ),
      ),
    );

    _lastHomePressTick = widget.controller.homePressTick;
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _drawerController.removeListener(_syncDrawerThresholds);
    _drawerController.dispose();
    _drawerVisible.dispose();
    _homePointerBlocked.dispose();
    _drawerPastMidpoint.dispose();
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _syncDrawerThresholds() {
    final v = _drawerController.value;
    final visible = v > 0.001;
    if (_drawerVisible.value != visible) {
      _drawerVisible.value = visible;
      if (!visible) {
        _dismissKeyboard();
      }
    }
    final blocked = v > 0.15;
    if (_homePointerBlocked.value != blocked) {
      _homePointerBlocked.value = blocked;
    }
    final pastMid = v > 0.45;
    if (_drawerPastMidpoint.value != pastMid) {
      _drawerPastMidpoint.value = pastMid;
    }
  }

  void _onControllerChanged() {
    if (widget.controller.homePressTick != _lastHomePressTick) {
      _lastHomePressTick = widget.controller.homePressTick;
      _closeDrawer();
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  void _openDrawer({
    bool focusSearch = false,
    bool allowAutoFocus = false,
    bool fromClosedGesture = false,
  }) {
    final bool wasClosed = _drawerController.value < 0.05 || fromClosedGesture;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _drawerController.value = 1.0;
    } else {
      _drawerController.animateTo(1.0, curve: Curves.easeOutCubic);
    }
    final shouldFocus =
        focusSearch ||
        (allowAutoFocus &&
            wasClosed &&
            widget.controller.settings.autoFocusSearch);
    if (shouldFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _drawerController.value > 0.0) {
          _searchFocusNode.requestFocus();
        }
      });
    } else {
      _dismissKeyboard();
    }
  }

  void _closeDrawer() {
    _dismissKeyboard();
    if (_searchController.text.isNotEmpty) {
      _searchController.clear();
    }
    if (_drawerController.value <= 0.0) return;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _drawerController.value = 0.0;
    } else {
      _drawerController.animateTo(0.0, curve: Curves.easeOutCubic);
    }
  }

  void _performGestureAction(GestureAction action) {
    switch (action) {
      case GestureAction.none:
        return;
      case GestureAction.notifications:
        HapticFeedback.lightImpact();
        widget.controller.expandNotifications();
      case GestureAction.search:
        HapticFeedback.selectionClick();
        _openDrawer(focusSearch: true, allowAutoFocus: false);
      case GestureAction.settings:
        HapticFeedback.selectionClick();
        _openSettings();
    }
  }

  void _handleHomeVerticalDragStart(DragStartDetails details) {
    _downwardDragAccum = 0;
    _swipeDownTriggered = false;
    _homeDragStartedClosed = _drawerController.value < 0.05;
  }

  void _handleHomeVerticalDragUpdate(
    DragUpdateDetails details,
    double screenHeight,
  ) {
    final dy = details.delta.dy;
    if (_drawerController.value == 0.0 && dy > 0) {
      _downwardDragAccum += dy;
      if (!_swipeDownTriggered && _downwardDragAccum > 68) {
        _swipeDownTriggered = true;
        _performGestureAction(widget.controller.settings.swipeDownAction);
      }
      return;
    }
    final next = (_drawerController.value - (dy / (screenHeight * 0.52)))
        .clamp(0.0, 1.0);
    _drawerController.value = next;
  }

  void _handleHomeVerticalDragEnd(DragEndDetails details) {
    final startedClosed = _homeDragStartedClosed;
    _homeDragStartedClosed = false;
    final velocity = details.primaryVelocity ?? 0;
    if (_drawerController.value == 0.0) {
      if (!_swipeDownTriggered && velocity > 900) {
        _performGestureAction(widget.controller.settings.swipeDownAction);
      }
      return;
    }
    if (velocity < -500 || (_drawerController.value > 0.25 && velocity <= 500)) {
      _openDrawer(
        focusSearch: false,
        allowAutoFocus: startedClosed,
        fromClosedGesture: startedClosed,
      );
    } else {
      _closeDrawer();
    }
  }

  void _handleDrawerDragUpdate(double dy) {
    _dismissKeyboard();
    final screenHeight = MediaQuery.sizeOf(context).height;
    final next = (_drawerController.value - (dy / (screenHeight * 0.55)))
        .clamp(0.0, 1.0);
    _drawerController.value = next;
  }

  void _handleDrawerDragEnd(double velocity) {
    _dismissKeyboard();
    if (velocity > 550 || (_drawerController.value < 0.72 && velocity >= -500)) {
      _closeDrawer();
    } else {
      _openDrawer(focusSearch: false, allowAutoFocus: false);
    }
  }

  void _showQuickNoteDialog() {
    HapticFeedback.selectionClick();
    final strings = widget.controller.strings;
    final isTr = widget.controller.settings.locale == AppLocale.tr;
    final noteController = TextEditingController(
      text: widget.controller.settings.quickNote,
    );
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final colorScheme = Theme.of(dialogContext).colorScheme;
        final textTheme = Theme.of(dialogContext).textTheme;
        return AlertDialog(
          title: Text(
            OmonTheme.upper(strings.quickNoteEditTitle, turkish: isTr),
            style: textTheme.titleMedium,
          ),
          content: TextField(
            controller: noteController,
            autofocus: true,
            maxLines: 3,
            maxLength: 140,
            cursorColor: colorScheme.onSurface,
            cursorRadius: Radius.zero,
            style: textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: strings.quickNotePlaceholder,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(
                  color: colorScheme.onSurface,
                  width: OmonTheme.borderWidth,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(
                  color: colorScheme.outline,
                  width: OmonTheme.thinBorderWidth,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(
                  color: colorScheme.onSurface,
                  width: OmonTheme.borderWidth,
                ),
              ),
            ),
          ),
          actions: <Widget>[
            if (widget.controller.settings.quickNote.isNotEmpty)
              TextButton(
                onPressed: () {
                  widget.controller.setQuickNote('');
                  Navigator.of(dialogContext).pop();
                },
                child: Text(OmonTheme.upper(strings.clear, turkish: isTr)),
              ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(OmonTheme.upper(strings.cancel, turkish: isTr)),
            ),
            FilledButton(
              onPressed: () {
                widget.controller.setQuickNote(noteController.text);
                Navigator.of(dialogContext).pop();
              },
              child: Text(OmonTheme.upper(strings.save, turkish: isTr)),
            ),
          ],
        );
      },
    ).whenComplete(noteController.dispose);
  }

  void _openSettings() {
    _dismissKeyboard();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(controller: widget.controller),
      ),
    );
  }

  void _showHomeMenu() {
    HapticFeedback.mediumImpact();
    final isDefault = widget.controller.systemInfo.isDefaultLauncher;
    final strings = widget.controller.strings;
    final isTr = widget.controller.settings.locale == AppLocale.tr;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (sheetContext) {
        final colorScheme = Theme.of(sheetContext).colorScheme;
        return Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.zero,
            border: Border(
              top: BorderSide(
                color: colorScheme.onSurface,
                width: OmonTheme.borderWidth,
              ),
            ),
          ),
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _HomeMenuRow(
                icon: Icons.wallpaper_sharp,
                title: OmonTheme.upper(strings.wallpaperAndStyle, turkish: isTr),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  widget.controller.openWallpaperPicker();
                },
              ),
              _HomeMenuRow(
                icon: Icons.tune_sharp,
                title: OmonTheme.upper(strings.settings, turkish: isTr),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _openSettings();
                },
              ),
              _HomeMenuRow(
                icon: isDefault ? Icons.check_box_sharp : Icons.home_sharp,
                title: OmonTheme.upper(
                  isDefault
                      ? strings.defaultLauncherSettings
                      : strings.setAsDefaultLauncher,
                  turkish: isTr,
                ),
                subtitle: isDefault
                    ? strings.defaultLauncherSubtitleActive
                    : strings.defaultLauncherSubtitleInactive,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  widget.controller.openHomeSettings();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final screenHeight = MediaQuery.sizeOf(context).height;
        final theme = Theme.of(context);
        final isDarkTheme = theme.brightness == Brightness.dark;
        final settings = widget.controller.settings;
        final strings = widget.controller.strings;
        final systemInfo = widget.controller.systemInfo;

        final useDarkForeground = settings.solidCanvas
            ? !isDarkTheme
            : (systemInfo.wallpaperSupportsDarkText &&
                  settings.wallpaperDim < 0.25);

        final homeFg = useDarkForeground
            ? const Color(0xFF000000)
            : const Color(0xFFFFFFFF);

        final Widget homeContent = RepaintBoundary(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onDoubleTap: settings.doubleTapAction == GestureAction.none
                ? null
                : () => _performGestureAction(settings.doubleTapAction),
            onLongPress: _showHomeMenu,
            onVerticalDragStart: _handleHomeVerticalDragStart,
            onVerticalDragUpdate: (d) =>
                _handleHomeVerticalDragUpdate(d, screenHeight),
            onVerticalDragEnd: _handleHomeVerticalDragEnd,
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (settings.showAtAGlance)
                    AtAGlanceHeader(
                      strings: strings,
                      use24HourClock: settings.use24HourClock,
                      showBattery: settings.showBattery,
                      showSystemStats: settings.showSystemStats,
                      ramFreeMb: systemInfo.ramFreeMb,
                      storageFreeGb: systemInfo.storageFreeGb,
                      showBorders: settings.showBorders,
                      solidCanvas: settings.solidCanvas,
                      useDarkForeground: useDarkForeground,
                      batteryLevel: systemInfo.batteryLevel,
                      isCharging: systemInfo.isCharging,
                      onTapDate: widget.controller.openCalendarApp,
                      onTapClock: widget.controller.openClockApp,
                    )
                  else
                    const SizedBox(height: 16),

                  if (settings.showQuickNote)
                    _QuickNoteBlock(
                      note: settings.quickNote,
                      placeholder: strings.quickNotePlaceholder,
                      showBorders: settings.showBorders,
                      solidCanvas: settings.solidCanvas,
                      useDarkForeground: useDarkForeground,
                      onTap: _showQuickNoteDialog,
                    ),

                  // Open minimalist breathing area + pinned home apps near bottom.
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: _PinnedHomeGrid(
                        controller: widget.controller,
                        apps: widget.controller.homeApps,
                        solidCanvas: settings.solidCanvas,
                        useDarkForeground: useDarkForeground,
                      ),
                    ),
                  ),

                  // Crisp swipe-up chevron to open App Drawer.
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () =>
                        _openDrawer(focusSearch: false, allowAutoFocus: true),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 6),
                      child: Center(
                        child: Icon(
                          Icons.keyboard_arrow_up_sharp,
                          size: 20,
                          color: homeFg.withValues(alpha: 0.72),
                        ),
                      ),
                    ),
                  ),

                  // Sharp Brutalist Dock
                  if (settings.showDock)
                    _BrutalistDock(
                      controller: widget.controller,
                      apps: widget.controller.dockApps,
                      solidCanvas: settings.solidCanvas,
                      useDarkForeground: useDarkForeground,
                    ),

                  // Sharp Brutalist Search Bar
                  if (settings.showSearchPill)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                      child: _BrutalistSearchBar(
                        strings: strings,
                        isTr: settings.locale == AppLocale.tr,
                        showBorders: settings.showBorders,
                        solidCanvas: settings.solidCanvas,
                        onTapSearch: () => _openDrawer(
                          focusSearch: true,
                          allowAutoFocus: false,
                        ),
                        onTapSettings: _openSettings,
                      ),
                    )
                  else
                    const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );

        final Widget animatedHome = FadeTransition(
          opacity: _homeFadeAnimation,
          child: ScaleTransition(
            scale: _homeScaleAnimation,
            child: homeContent,
          ),
        );

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (_drawerController.value > 0.02) {
              _closeDrawer();
            }
          },
          child: ValueListenableBuilder<bool>(
            valueListenable: _drawerPastMidpoint,
            builder: (context, drawerPastMid, child) {
              final statusIconsDark = drawerPastMid
                  ? !isDarkTheme
                  : useDarkForeground;
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: Colors.transparent,
                  statusBarIconBrightness: statusIconsDark
                      ? Brightness.dark
                      : Brightness.light,
                  systemNavigationBarIconBrightness: statusIconsDark
                      ? Brightness.dark
                      : Brightness.light,
                ),
                child: child!,
              );
            },
            child: Scaffold(
              backgroundColor: settings.solidCanvas
                  ? (isDarkTheme
                        ? const Color(0xFF000000)
                        : const Color(0xFFFFFFFF))
                  : Colors.transparent,
              resizeToAvoidBottomInset: false,
              body: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  // Full-bleed opaque monochrome canvas covering behind system bars.
                  if (settings.solidCanvas)
                    ColoredBox(
                      color: isDarkTheme
                          ? const Color(0xFF000000)
                          : const Color(0xFFFFFFFF),
                    ),

                  // Wallpaper dim scrim (only when not on solid monochrome canvas).
                  if (!settings.solidCanvas && settings.wallpaperDim > 0.0)
                    IgnorePointer(
                      child: FadeTransition(
                        opacity: _homeFadeAnimation,
                        child: ColoredBox(
                          color: (useDarkForeground
                                  ? const Color(0xFFFFFFFF)
                                  : const Color(0xFF000000))
                              .withValues(alpha: settings.wallpaperDim),
                        ),
                      ),
                    ),

                  // Home surface (GPU-composited fade + scale, zero rebuilds on drag).
                  ValueListenableBuilder<bool>(
                    valueListenable: _homePointerBlocked,
                    child: animatedHome,
                    builder: (context, blocked, child) {
                      return IgnorePointer(ignoring: blocked, child: child);
                    },
                  ),

                  // App Drawer overlay (Offstage + ExcludeFocus + TickerMode when closed).
                  Positioned.fill(
                    child: ValueListenableBuilder<bool>(
                      valueListenable: _drawerVisible,
                      child: _cachedDrawerTransition,
                      builder: (context, visible, child) {
                        return Offstage(
                          offstage: !visible,
                          child: ExcludeFocus(
                            excluding: !visible,
                            child: TickerMode(enabled: visible, child: child!),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HomeMenuRow extends StatelessWidget {
  const _HomeMenuRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      borderRadius: BorderRadius.zero,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: colorScheme.outlineVariant, width: 1),
          ),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 20, color: colorScheme.onSurface),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge,
                  ),
                  if (subtitle != null) ...<Widget>[
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PinnedHomeGrid extends StatelessWidget {
  const _PinnedHomeGrid({
    required this.controller,
    required this.apps,
    required this.solidCanvas,
    required this.useDarkForeground,
  });

  final LauncherController controller;
  final List<AppEntry> apps;
  final bool solidCanvas;
  final bool useDarkForeground;

  @override
  Widget build(BuildContext context) {
    if (apps.isEmpty) return const SizedBox.shrink();
    final settings = controller.settings;
    final columns = settings.dockSlots;
    final iconSize = (settings.resolvedIconSize - (columns >= 5 ? 4 : 0))
        .clamp(40.0, 56.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: apps.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: 8,
          crossAxisSpacing: 4,
          childAspectRatio: settings.showHomeLabels ? 0.84 : 1.05,
        ),
        itemBuilder: (context, index) {
          final app = apps[index];
          return AppIconTile(
            app: app,
            displayLabel: controller.displayLabelFor(app),
            iconListenable: controller.iconListenableFor(app.packageName),
            showBorders: settings.showBorders,
            iconSize: iconSize,
            showLabel: settings.showHomeLabels,
            overWallpaper: !solidCanvas,
            useDarkForeground: useDarkForeground,
            onTap: () => controller.launchApp(app),
            onLongPress: () => showAppActionSheet(
              context: context,
              controller: controller,
              app: app,
            ),
          );
        },
      ),
    );
  }
}

class _BrutalistDock extends StatelessWidget {
  const _BrutalistDock({
    required this.controller,
    required this.apps,
    required this.solidCanvas,
    required this.useDarkForeground,
  });

  final LauncherController controller;
  final List<AppEntry> apps;
  final bool solidCanvas;
  final bool useDarkForeground;

  @override
  Widget build(BuildContext context) {
    if (apps.isEmpty) return const SizedBox(height: 8);
    final colorScheme = Theme.of(context).colorScheme;
    final settings = controller.settings;
    final iconSize = (settings.resolvedIconSize - (settings.dockSlots >= 5 ? 4 : 0))
        .clamp(42.0, 54.0);

    final borderColor = solidCanvas
        ? colorScheme.onSurface
        : (useDarkForeground
              ? const Color(0xCC000000)
              : const Color(0xCCFFFFFF));
    final dockBg = solidCanvas
        ? colorScheme.surface
        : (useDarkForeground
              ? const Color(0xCCFFFFFF)
              : const Color(0xB3000000));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: settings.showBorders
            ? BoxDecoration(
                color: dockBg,
                borderRadius: BorderRadius.zero,
                border: Border.all(
                  color: borderColor,
                  width: OmonTheme.borderWidth,
                ),
              )
            : null,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: apps
              .map((app) {
                return Expanded(
                  child: AppIconTile(
                    app: app,
                    displayLabel: controller.displayLabelFor(app),
                    iconListenable: controller.iconListenableFor(
                      app.packageName,
                    ),
                    showBorders: settings.showBorders,
                    iconSize: iconSize,
                    showLabel: false,
                    overWallpaper: !solidCanvas,
                    useDarkForeground: useDarkForeground,
                    onTap: () => controller.launchApp(app),
                    onLongPress: () => showAppActionSheet(
                      context: context,
                      controller: controller,
                      app: app,
                    ),
                  ),
                );
              })
              .toList(growable: false),
        ),
      ),
    );
  }
}

class _BrutalistSearchBar extends StatelessWidget {
  const _BrutalistSearchBar({
    required this.strings,
    required this.isTr,
    required this.showBorders,
    required this.solidCanvas,
    required this.onTapSearch,
    required this.onTapSettings,
  });

  final AppStrings strings;
  final bool isTr;
  final bool showBorders;
  final bool solidCanvas;
  final VoidCallback onTapSearch;
  final VoidCallback onTapSettings;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final bgColor = solidCanvas
        ? colorScheme.surface
        : colorScheme.surface.withValues(alpha: 0.90);

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.zero,
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.zero,
        onTap: () {
          HapticFeedback.selectionClick();
          onTapSearch();
        },
        child: Container(
          height: 50,
          padding: const EdgeInsets.only(left: 16, right: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.zero,
            border: Border.all(
              color: showBorders ? colorScheme.onSurface : colorScheme.outline,
              width: showBorders
                  ? OmonTheme.borderWidth
                  : OmonTheme.thinBorderWidth,
            ),
          ),
          child: Row(
            children: <Widget>[
              Icon(Icons.search_sharp, size: 20, color: colorScheme.onSurface),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  OmonTheme.upper(strings.searchApps, turkish: isTr),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              IconButton(
                tooltip: strings.settings,
                icon: Icon(
                  Icons.tune_sharp,
                  size: 20,
                  color: colorScheme.onSurface,
                ),
                onPressed: onTapSettings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickNoteBlock extends StatelessWidget {
  const _QuickNoteBlock({
    required this.note,
    required this.placeholder,
    required this.showBorders,
    required this.solidCanvas,
    required this.useDarkForeground,
    required this.onTap,
  });

  final String note;
  final String placeholder;
  final bool showBorders;
  final bool solidCanvas;
  final bool useDarkForeground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = useDarkForeground
        ? const Color(0xFF000000)
        : const Color(0xFFFFFFFF);
    final bg = solidCanvas
        ? Colors.transparent
        : (useDarkForeground
              ? const Color(0xB3FFFFFF)
              : const Color(0x99000000));
    final isEmpty = note.trim().isEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.zero,
        child: InkWell(
          borderRadius: BorderRadius.zero,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: showBorders
                ? BoxDecoration(
                    borderRadius: BorderRadius.zero,
                    border: Border.all(
                      color: fg.withValues(alpha: isEmpty ? 0.35 : 0.72),
                      width: OmonTheme.thinBorderWidth,
                    ),
                  )
                : null,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.edit_note_sharp,
                  size: 16,
                  color: fg.withValues(alpha: isEmpty ? 0.55 : 0.85),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isEmpty ? placeholder : note,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      height: 1.35,
                      color: fg.withValues(alpha: isEmpty ? 0.55 : 0.90),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/app_entry.dart';
import '../models/launcher_settings.dart';
import '../state/launcher_controller.dart';
import '../theme/omon_theme.dart';
import 'app_action_sheet.dart';
import 'app_icon_tile.dart';

/// Monochrome brutalist app drawer supporting Grid & List layouts,
/// frequent apps strip, A-Z index rail, and instant search.
class AppDrawerSheet extends StatefulWidget {
  const AppDrawerSheet({
    super.key,
    required this.controller,
    required this.searchFocusNode,
    required this.searchController,
    required this.onRequestClose,
    required this.onOpenSettings,
    required this.onDragUpdate,
    required this.onDragEnd,
  });

  final LauncherController controller;
  final FocusNode searchFocusNode;
  final TextEditingController searchController;
  final VoidCallback onRequestClose;
  final VoidCallback onOpenSettings;
  final ValueChanged<double> onDragUpdate;
  final ValueChanged<double> onDragEnd;

  @override
  State<AppDrawerSheet> createState() => _AppDrawerSheetState();
}

class _AppDrawerSheetState extends State<AppDrawerSheet> {
  final ScrollController _scrollController = ScrollController();
  String _query = '';
  String? _activeScrubLetter;
  bool _draggingDrawerDown = false;
  double _drawerPullAccum = 0;
  DateTime? _lastPullTime;
  double _estimatedPullVelocity = 0;

  void _dismissKeyboard() {
    if (widget.searchFocusNode.hasFocus) {
      widget.searchFocusNode.unfocus();
    }
    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  void initState() {
    super.initState();
    widget.searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    widget.searchController.removeListener(_onSearchChanged);
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final next = widget.searchController.text;
    if (next != _query) {
      setState(() => _query = next);
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    }
  }

  void _jumpToLetter({
    required String letter,
    required List<AppEntry> apps,
    required bool isList,
    required int columns,
    required double itemExtent,
    required double headerOffset,
  }) {
    final index = apps.indexWhere(
      (a) => widget.controller.indexLetterFor(a) == letter,
    );
    if (index < 0 || !_scrollController.hasClients) return;
    final row = isList ? index : (index ~/ columns);
    final target = (headerOffset + row * itemExtent).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    _scrollController.jumpTo(target);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final colorScheme = Theme.of(context).colorScheme;
        final textTheme = Theme.of(context).textTheme;
        final media = MediaQuery.of(context);
        final textScale = media.textScaler.scale(1.0).clamp(1.0, 1.8);
        final settings = widget.controller.settings;
        final strings = widget.controller.strings;
        final isTr = settings.locale == AppLocale.tr;

        final isList = settings.drawerLayout == DrawerLayout.list;
        final columns = settings.drawerColumns;
        final iconSize = settings.resolvedIconSize;
        final listIconSize = (iconSize * 0.72).clamp(32.0, 44.0);
        final listItemExtent = (listIconSize + 20 * textScale).clamp(56.0, 88.0);
        final gridRowExtent =
            iconSize + 18 + (settings.showDrawerLabels ? (22 * textScale) : 0);

        final allVisible = widget.controller.visibleDrawerApps;
        final trimmedQuery = _query.trim();
        final filtered = trimmedQuery.isEmpty
            ? allVisible
            : allVisible
                  .where(
                    (app) => app.matchesQuery(
                      trimmedQuery,
                      customLabel: widget.controller.customLabelFor(
                        app.packageName,
                      ),
                    ),
                  )
                  .toList(growable: false);

        final recent = (trimmedQuery.isEmpty && settings.showRecentApps)
            ? widget.controller.recentApps
            : const <AppEntry>[];

        final recentRowExtent = iconSize + 18 + (22 * textScale);
        // Header (top 10 + ~16*textScale + bottom 6) + recent grid (bottom 8) + divider (9)
        // + all-apps header (top 10 + ~16*textScale + bottom 4).
        final allAppsHeaderHeight = 14.0 + (16.0 * textScale);
        final recentHeaderOffset = recent.isNotEmpty
            ? (32.0 +
                  (16.0 * textScale) +
                  recentRowExtent +
                  17.0 +
                  allAppsHeaderHeight)
            : allAppsHeaderHeight;
        final appCountBadge = trimmedQuery.isEmpty
            ? '[${filtered.length}]'
            : '[${filtered.length}/${allVisible.length}]';

        final isAlphaSort =
            settings.drawerSortOrder == DrawerSortOrder.alphabetical;
        final availableLetters = <String>[];
        if (trimmedQuery.isEmpty && settings.showAlphabetIndex && isAlphaSort) {
          final seen = <String>{};
          for (final app in filtered) {
            final letter = widget.controller.indexLetterFor(app);
            if (seen.add(letter)) {
              availableLetters.add(letter);
            }
          }
        }
        final showIndexRail = availableLetters.length > 6;

        final isDark = Theme.of(context).brightness == Brightness.dark;
        final drawerBg = isDark
            ? const Color(0xFF000000)
            : const Color(0xFFFFFFFF);

        return Material(
          color: drawerBg,
          child: Container(
            decoration: BoxDecoration(
              color: drawerBg,
              border: Border(
                top: BorderSide(
                  color: colorScheme.onSurface,
                  width: OmonTheme.borderWidth,
                ),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: <Widget>[
                  // Top drag zone + sharp rectangular search field.
                  GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onVerticalDragStart: (_) => _dismissKeyboard(),
                    onVerticalDragUpdate: (details) {
                      _dismissKeyboard();
                      widget.onDragUpdate(details.delta.dy);
                    },
                    onVerticalDragEnd: (details) {
                      _dismissKeyboard();
                      widget.onDragEnd(details.primaryVelocity ?? 0);
                    },
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 40,
                            height: 3,
                            margin: const EdgeInsets.only(bottom: 12),
                            color: colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                          _DrawerSearchField(
                            controller: widget.searchController,
                            focusNode: widget.searchFocusNode,
                            strings: strings,
                            isTr: isTr,
                            showBorders: settings.showBorders,
                            hasQuery: _query.isNotEmpty,
                            onSubmitted: () {
                              if (filtered.isNotEmpty) {
                                widget.controller.launchApp(filtered.first);
                                widget.onRequestClose();
                              }
                            },
                            onOpenSettings: widget.onOpenSettings,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(height: 1, color: colorScheme.outlineVariant),
                  Expanded(
                    child: Stack(
                      children: <Widget>[
                        if (widget.controller.isLoading)
                          const Center(
                            child: SizedBox(
                              width: 140,
                              child: LinearProgressIndicator(minHeight: 3),
                            ),
                          )
                        else if (widget.controller.loadError != null &&
                            allVisible.isEmpty)
                          _DrawerMessageState(
                            icon: Icons.error_outline_sharp,
                            title: OmonTheme.upper(
                              strings.loadErrorTitle,
                              turkish: isTr,
                            ),
                            subtitle: widget.controller.loadError!,
                            actionLabel: OmonTheme.upper(
                              strings.retry,
                              turkish: isTr,
                            ),
                            onAction: widget.controller.refreshApps,
                          )
                        else if (filtered.isEmpty)
                          _DrawerMessageState(
                            icon: Icons.search_off_sharp,
                            title: OmonTheme.upper(
                              trimmedQuery.isEmpty
                                  ? strings.noAppsToShow
                                  : strings.noAppsMatch,
                              turkish: isTr,
                            ),
                            subtitle: trimmedQuery.isEmpty
                                ? strings.hiddenAppsHint
                                : '"$trimmedQuery"',
                            actionLabel: trimmedQuery.isNotEmpty
                                ? OmonTheme.upper(
                                    strings.clearSearch,
                                    turkish: isTr,
                                  )
                                : null,
                            onAction: trimmedQuery.isNotEmpty
                                ? widget.searchController.clear
                                : null,
                          )
                        else
                          NotificationListener<ScrollNotification>(
                            onNotification: (notification) {
                              if (notification is ScrollStartNotification) {
                                if (notification.dragDetails != null) {
                                  _dismissKeyboard();
                                }
                                _draggingDrawerDown = false;
                                _drawerPullAccum = 0;
                                _estimatedPullVelocity = 0;
                                _lastPullTime = null;
                              } else if (notification
                                      is OverscrollNotification &&
                                  notification.dragDetails != null &&
                                  notification.overscroll < 0 &&
                                  _scrollController.hasClients &&
                                  _scrollController.offset <= 1.0) {
                                _dismissKeyboard();
                                final delta = -notification.overscroll;
                                final now = DateTime.now();
                                if (_lastPullTime != null) {
                                  final dtMs = now
                                      .difference(_lastPullTime!)
                                      .inMilliseconds;
                                  if (dtMs > 0) {
                                    _estimatedPullVelocity =
                                        (delta / dtMs) * 1000.0;
                                  }
                                }
                                _lastPullTime = now;
                                _draggingDrawerDown = true;
                                _drawerPullAccum += delta;
                                widget.onDragUpdate(delta);
                              } else if (notification
                                      is ScrollUpdateNotification &&
                                  _draggingDrawerDown &&
                                  _scrollController.hasClients &&
                                  _scrollController.offset > 2.0) {
                                // User reversed direction back into the app list.
                                _draggingDrawerDown = false;
                                _drawerPullAccum = 0;
                                _estimatedPullVelocity = 0;
                                _lastPullTime = null;
                                widget.onDragEnd(-1000);
                              } else if (notification
                                  is ScrollEndNotification) {
                                if (_draggingDrawerDown) {
                                  final releaseVelocity =
                                      _drawerPullAccum > 90
                                      ? _estimatedPullVelocity.clamp(
                                          600.0,
                                          4000.0,
                                        )
                                      : _estimatedPullVelocity;
                                  _draggingDrawerDown = false;
                                  _drawerPullAccum = 0;
                                  _estimatedPullVelocity = 0;
                                  _lastPullTime = null;
                                  _dismissKeyboard();
                                  widget.onDragEnd(releaseVelocity);
                                }
                              }
                              return false;
                            },
                            child: CustomScrollView(
                              controller: _scrollController,
                              physics: const ClampingScrollPhysics(),
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              slivers: <Widget>[
                                if (recent.isNotEmpty) ...<Widget>[
                                  SliverToBoxAdapter(
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        10,
                                        16,
                                        6,
                                      ),
                                      child: Text(
                                        OmonTheme.upper(
                                          strings.frequentApps,
                                          turkish: isTr,
                                        ),
                                        style: textTheme.labelSmall?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                          letterSpacing: 1.2,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SliverPadding(
                                    padding: EdgeInsets.fromLTRB(
                                      12,
                                      0,
                                      showIndexRail ? 30 : 12,
                                      8,
                                    ),
                                    sliver: SliverGrid(
                                      delegate: SliverChildBuilderDelegate(
                                        (context, index) {
                                          final app = recent[index];
                                          return AppIconTile(
                                            app: app,
                                            displayLabel: widget.controller
                                                .displayLabelFor(app),
                                            iconListenable: widget.controller
                                                .iconListenableFor(
                                                  app.packageName,
                                                ),
                                            showBorders: settings.showBorders,
                                            iconSize: iconSize,
                                            showLabel:
                                                settings.showDrawerLabels,
                                            onTap: () {
                                              widget.controller.launchApp(app);
                                              widget.onRequestClose();
                                            },
                                            onLongPress: () =>
                                                showAppActionSheet(
                                                  context: context,
                                                  controller: widget.controller,
                                                  app: app,
                                                ),
                                          );
                                        },
                                        childCount: recent.length,
                                      ),
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: columns,
                                            mainAxisExtent: recentRowExtent,
                                          ),
                                    ),
                                  ),
                                  SliverToBoxAdapter(
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 4,
                                      ),
                                      height: 1,
                                      color: colorScheme.outline,
                                    ),
                                  ),
                                ],
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      16,
                                      10,
                                      showIndexRail ? 32 : 16,
                                      4,
                                    ),
                                    child: Row(
                                      children: <Widget>[
                                        Expanded(
                                          child: Text(
                                            OmonTheme.upper(
                                              strings.allApps,
                                              turkish: isTr,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: textTheme.labelSmall
                                                ?.copyWith(
                                                  color: colorScheme
                                                      .onSurfaceVariant,
                                                  letterSpacing: 1.2,
                                                ),
                                          ),
                                        ),
                                        Text(
                                          appCountBadge,
                                          style: textTheme.labelSmall?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                            fontFeatures: const <FontFeature>[
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (isList)
                                  SliverPadding(
                                    padding: EdgeInsets.fromLTRB(
                                      0,
                                      4,
                                      showIndexRail ? 28 : 0,
                                      media.viewInsets.bottom +
                                          media.padding.bottom +
                                          24,
                                    ),
                                    sliver: SliverFixedExtentList(
                                      itemExtent: listItemExtent,
                                      delegate: SliverChildBuilderDelegate(
                                        (context, index) {
                                          final app = filtered[index];
                                          return _BrutalistAppListRow(
                                            app: app,
                                            displayLabel: widget.controller
                                                .displayLabelFor(app),
                                            trailingBadge:
                                                settings.drawerSortOrder ==
                                                    DrawerSortOrder.mostUsed
                                                ? '${widget.controller.launchCountFor(app.packageName)}x'
                                                : widget.controller
                                                      .indexLetterFor(app),
                                            iconListenable: widget.controller
                                                .iconListenableFor(
                                                  app.packageName,
                                                ),
                                            iconSize: listIconSize,
                                            showBorders: settings.showBorders,
                                            onTap: () {
                                              widget.controller.launchApp(app);
                                              widget.onRequestClose();
                                            },
                                            onLongPress: () =>
                                                showAppActionSheet(
                                                  context: context,
                                                  controller: widget.controller,
                                                  app: app,
                                                ),
                                          );
                                        },
                                        childCount: filtered.length,
                                      ),
                                    ),
                                  )
                                else
                                  SliverPadding(
                                    padding: EdgeInsets.fromLTRB(
                                      12,
                                      4,
                                      showIndexRail ? 30 : 12,
                                      media.viewInsets.bottom +
                                          media.padding.bottom +
                                          28,
                                    ),
                                    sliver: SliverGrid(
                                      delegate: SliverChildBuilderDelegate(
                                        (context, index) {
                                          final app = filtered[index];
                                          return AppIconTile(
                                            app: app,
                                            displayLabel: widget.controller
                                                .displayLabelFor(app),
                                            iconListenable: widget.controller
                                                .iconListenableFor(
                                                  app.packageName,
                                                ),
                                            showBorders: settings.showBorders,
                                            iconSize: iconSize,
                                            showLabel:
                                                settings.showDrawerLabels,
                                            onTap: () {
                                              widget.controller.launchApp(app);
                                              widget.onRequestClose();
                                            },
                                            onLongPress: () =>
                                                showAppActionSheet(
                                                  context: context,
                                                  controller: widget.controller,
                                                  app: app,
                                                ),
                                          );
                                        },
                                        childCount: filtered.length,
                                      ),
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: columns,
                                            mainAxisExtent: gridRowExtent,
                                          ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        if (showIndexRail)
                          Positioned(
                            right: 4,
                            top: 8,
                            bottom: media.padding.bottom + 20,
                            child: _AlphabetScrubber(
                              letters: availableLetters,
                              activeLetter: _activeScrubLetter,
                              onSelectLetter: (letter) {
                                _dismissKeyboard();
                                if (_activeScrubLetter != letter) {
                                  HapticFeedback.selectionClick();
                                  setState(() => _activeScrubLetter = letter);
                                }
                                _jumpToLetter(
                                  letter: letter,
                                  apps: filtered,
                                  isList: isList,
                                  columns: columns,
                                  itemExtent: isList
                                      ? listItemExtent
                                      : gridRowExtent,
                                  headerOffset: recentHeaderOffset,
                                );
                              },
                              onEnd: () {
                                if (_activeScrubLetter != null) {
                                  setState(() => _activeScrubLetter = null);
                                }
                              },
                            ),
                          ),
                        if (_activeScrubLetter != null)
                          Positioned(
                            right: 44,
                            top: 40,
                            child: IgnorePointer(
                              child: Container(
                                width: 52,
                                height: 52,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: colorScheme.onSurface,
                                  borderRadius: BorderRadius.zero,
                                  border: Border.all(
                                    color: colorScheme.surface,
                                    width: OmonTheme.borderWidth,
                                  ),
                                ),
                                child: Text(
                                  _activeScrubLetter!,
                                  style: textTheme.headlineMedium?.copyWith(
                                    color: colorScheme.surface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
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

class _BrutalistAppListRow extends StatelessWidget {
  const _BrutalistAppListRow({
    required this.app,
    required this.displayLabel,
    required this.trailingBadge,
    required this.iconListenable,
    required this.iconSize,
    required this.showBorders,
    required this.onTap,
    required this.onLongPress,
  });

  final AppEntry app;
  final String displayLabel;
  final String trailingBadge;
  final ValueListenable<Uint8List?> iconListenable;
  final double iconSize;
  final bool showBorders;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      label: displayLabel,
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
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: colorScheme.outlineVariant, width: 1),
            ),
          ),
          child: Row(
            children: <Widget>[
              SharpAppIcon(
                label: displayLabel,
                iconListenable: iconListenable,
                size: iconSize,
                showBorder: showBorders,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  displayLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                trailingBadge,
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.65),
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrawerSearchField extends StatelessWidget {
  const _DrawerSearchField({
    required this.controller,
    required this.focusNode,
    required this.strings,
    required this.isTr,
    required this.showBorders,
    required this.hasQuery,
    required this.onSubmitted,
    required this.onOpenSettings,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final AppStrings strings;
  final bool isTr;
  final bool showBorders;
  final bool hasQuery;
  final VoidCallback onSubmitted;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.zero,
        border: Border.all(
          color: showBorders ? colorScheme.onSurface : colorScheme.outline,
          width: showBorders
              ? OmonTheme.borderWidth
              : OmonTheme.thinBorderWidth,
        ),
      ),
      padding: const EdgeInsets.only(left: 14, right: 4),
      child: Row(
        children: <Widget>[
          Icon(Icons.search_sharp, size: 20, color: colorScheme.onSurface),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              autofocus: false,
              textInputAction: TextInputAction.go,
              onSubmitted: (_) => onSubmitted(),
              style: textTheme.bodyLarge,
              cursorColor: colorScheme.onSurface,
              cursorWidth: 2,
              cursorRadius: Radius.zero,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: OmonTheme.upper(strings.searchApps, turkish: isTr),
                hintStyle: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
          if (hasQuery)
            IconButton(
              tooltip: strings.clear,
              icon: Icon(
                Icons.close_sharp,
                size: 20,
                color: colorScheme.onSurface,
              ),
              onPressed: controller.clear,
            )
          else
            IconButton(
              tooltip: strings.settings,
              icon: Icon(
                Icons.tune_sharp,
                size: 20,
                color: colorScheme.onSurface,
              ),
              onPressed: onOpenSettings,
            ),
        ],
      ),
    );
  }
}

class _AlphabetScrubber extends StatelessWidget {
  const _AlphabetScrubber({
    required this.letters,
    required this.activeLetter,
    required this.onSelectLetter,
    required this.onEnd,
  });

  final List<String> letters;
  final String? activeLetter;
  final ValueChanged<String> onSelectLetter;
  final VoidCallback onEnd;

  void _handlePosition(double localY, double height) {
    if (letters.isEmpty || height <= 0) return;
    final ratio = (localY / height).clamp(0.0, 0.9999);
    final idx = (ratio * letters.length).floor().clamp(0, letters.length - 1);
    onSelectLetter(letters[idx]);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: (d) => _handlePosition(d.localPosition.dy, height),
          onVerticalDragUpdate: (d) =>
              _handlePosition(d.localPosition.dy, height),
          onVerticalDragEnd: (_) => onEnd(),
          onVerticalDragCancel: onEnd,
          onTapDown: (d) => _handlePosition(d.localPosition.dy, height),
          onTapUp: (_) => onEnd(),
          child: SizedBox(
            width: 24,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: letters
                  .map((letter) {
                    final isSelected = letter == activeLetter;
                    return Container(
                      width: 18,
                      height: 15,
                      alignment: Alignment.center,
                      color: isSelected
                          ? colorScheme.onSurface
                          : Colors.transparent,
                      child: Text(
                        letter,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: isSelected
                              ? colorScheme.surface
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  })
                  .toList(growable: false),
            ),
          ),
        );
      },
    );
  }
}

class _DrawerMessageState extends StatelessWidget {
  const _DrawerMessageState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.zero,
            border: Border.all(
              color: colorScheme.onSurface,
              width: OmonTheme.borderWidth,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 32, color: colorScheme.onSurface),
              const SizedBox(height: 12),
              Text(
                title,
                style: textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (actionLabel != null && onAction != null) ...<Widget>[
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
